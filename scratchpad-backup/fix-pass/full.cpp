//===-- CDSPass.cpp - xxx -------------------------------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// This file is distributed under the University of Illinois Open Source
// License. See LICENSE.TXT for details.
//
//===----------------------------------------------------------------------===//
//
// This file is a modified version of ThreadSanitizer.cpp, a part of a race detector.
//
// The tool is under development, for the details about previous versions see
// http://code.google.com/p/data-race-test
//
// The instrumentation phase is quite simple:
//   - Insert calls to run-time library before every memory access.
//      - Optimizations may apply to avoid instrumenting some of the accesses.
//   - Insert calls at function entry/exit.
// The rest is handled by the run-time library.
//===----------------------------------------------------------------------===//

#include "llvm/ADT/Statistic.h"
#include "llvm/ADT/StringExtras.h"
#include "llvm/ADT/SmallString.h"
#include "llvm/Analysis/ValueTracking.h"
#include "llvm/Analysis/CaptureTracking.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/PostDominators.h"
#include "llvm/IR/BasicBlock.h"
#include "llvm/IR/DebugInfo.h"
#include "llvm/IR/Verifier.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/Function.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/IntrinsicInst.h"
#include "llvm/IR/LLVMContext.h"
#include "llvm/IR/Module.h"
#include "llvm/IR/PassManager.h"
#include "llvm/Pass.h"
#include "llvm/Passes/PassBuilder.h"
#include "llvm/Passes/PassPlugin.h"
#include "llvm/TargetParser/Triple.h"
#include "llvm/ADT/bit.h"
#include "llvm/ProfileData/InstrProf.h"
#include "llvm/Support/raw_ostream.h"
#include "llvm/Support/AtomicOrdering.h"
#include "llvm/Support/Debug.h"
#include "llvm/Support/CommandLine.h"
#include "llvm/Transforms/Scalar.h"
#include "llvm/Transforms/Utils/BasicBlockUtils.h"
#include "llvm/Transforms/Utils/EscapeEnumerator.h"
#include <vector>

using namespace llvm;

#define CDS_DEBUG
#define DEBUG_TYPE "CDS"
#include <llvm/IR/DebugLoc.h>

Value *getPosition( Instruction * I, IRBuilder <> &IRB, bool print = false)
{
	const DebugLoc & debug_location = I->getDebugLoc ();
	std::string position_string;
	{
		llvm::raw_string_ostream position_stream (position_string);
		debug_location . print (position_stream);
	}

	if (print) {
		errs() << position_string << "\n";
	}

	return IRB.CreateGlobalString (position_string);
}

static inline bool checkSignature(Function * func, Value * args[]) {
	FunctionType * FType = func->getFunctionType();
	for (unsigned i = 0 ; i < FType->getNumParams(); i++) {
		if (FType->getParamType(i) != args[i]->getType()) {
#ifdef CDS_DEBUG
			errs() << "expects: " << *FType->getParamType(i)
					<< "\tbut receives: " << *args[i]->getType() << "\n";
#endif
			return false;
		}
	}

	return true;
}

STATISTIC(NumInstrumentedReads, "Number of instrumented reads");
STATISTIC(NumInstrumentedWrites, "Number of instrumented writes");
STATISTIC(NumOmittedReadsBeforeWrite,
          "Number of reads ignored due to following writes");
STATISTIC(NumAccessesWithBadSize, "Number of accesses with bad size");
// STATISTIC(NumInstrumentedVtableWrites, "Number of vtable ptr writes");
// STATISTIC(NumInstrumentedVtableReads, "Number of vtable ptr reads");
STATISTIC(NumOmittedReadsFromConstantGlobals,
          "Number of reads from constant globals");
STATISTIC(NumOmittedReadsFromVtable, "Number of vtable reads");
STATISTIC(NumOmittedNonCaptured, "Number of accesses ignored due to capturing");

// static const char *const kCDSModuleCtorName = "cds.module_ctor";
// static const char *const kCDSInitName = "cds_init";

Type * OrdTy;
Type * IntPtrTy;
Type * Int8PtrTy;
Type * Int16PtrTy;
Type * Int32PtrTy;
Type * Int64PtrTy;

Type * VoidTy;

static const size_t kNumberOfAccessSizes = 4;

int getAtomicOrderIndex(AtomicOrdering order) {
	switch (order) {
		case AtomicOrdering::Monotonic: 
			return (int)AtomicOrderingCABI::relaxed;
		//case AtomicOrdering::Consume:		// not specified yet
		//	return AtomicOrderingCABI::consume;
		case AtomicOrdering::Acquire: 
			return (int)AtomicOrderingCABI::acquire;
		case AtomicOrdering::Release: 
			return (int)AtomicOrderingCABI::release;
		case AtomicOrdering::AcquireRelease: 
			return (int)AtomicOrderingCABI::acq_rel;
		case AtomicOrdering::SequentiallyConsistent: 
			return (int)AtomicOrderingCABI::seq_cst;
		default:
			// unordered or Not Atomic
			return -1;
	}
}

AtomicOrderingCABI indexToAtomicOrder(int index) {
	switch (index) {
		case 0:
			return AtomicOrderingCABI::relaxed;
		case 1:
			return AtomicOrderingCABI::consume;
		case 2:
			return AtomicOrderingCABI::acquire;
		case 3:
			return AtomicOrderingCABI::release;
		case 4:
			return AtomicOrderingCABI::acq_rel;
		case 5:
			return AtomicOrderingCABI::seq_cst;
		default:
			errs() << "Bad Atomic index\n";
			return AtomicOrderingCABI::seq_cst;
	}
}

/* According to atomic_base.h: __cmpexch_failure_order */
int AtomicCasFailureOrderIndex(int index) {
	AtomicOrderingCABI succ_order = indexToAtomicOrder(index);
	AtomicOrderingCABI fail_order;
	if (succ_order == AtomicOrderingCABI::acq_rel)
		fail_order = AtomicOrderingCABI::acquire;
	else if (succ_order == AtomicOrderingCABI::release) 
		fail_order = AtomicOrderingCABI::relaxed;
	else
		fail_order = succ_order;

	return (int) fail_order;
}

/* The original function checkSanitizerInterfaceFunction was defined
 * in llvm/Transforms/Utils/ModuleUtils.h
 */
static Function * checkCDSPassInterfaceFunction(Value *FuncOrBitcast) {
	if (isa<Function>(FuncOrBitcast))
		return cast<Function>(FuncOrBitcast);
	FuncOrBitcast->print(errs());
	errs() << "\n";
	std::string Err;
	raw_string_ostream Stream(Err);
	Stream << "CDSPass interface function redefined: " << *FuncOrBitcast;
	report_fatal_error(StringRef(Err));
}

static bool isIntOrPtrOrFP(Type *Ty) {
	return Ty->isIntegerTy() || Ty->isPointerTy() || Ty->isFloatingPointTy();
}

namespace {
	struct CDSPass {
		bool runOnFunction(Function &F);
		bool doInitialization(Module &M);

	private:
		void initializeCallbacks(Module &M);
		bool instrumentLoadOrStore(Instruction *I, const DataLayout &DL);
		bool instrumentVolatile(Instruction *I, const DataLayout &DL);
		bool instrumentMemIntrinsic(Instruction *I);
		bool instrumentAtomic(Instruction *I, const DataLayout &DL);
		bool shouldInstrumentBeforeAtomics(Instruction *I);
		void chooseInstructionsToInstrument(SmallVectorImpl<Instruction *> &Local,
											SmallVectorImpl<Instruction *> &All,
											const DataLayout &DL);
		bool addrPointsToConstantData(Value *Addr);
		bool allocaMayBeAccessedAtomically(AllocaInst *AI);
		int getMemoryAccessFuncIndex(Type *OrigTy, const DataLayout &DL);

		/* per function: allocaMayBeAccessedAtomically's answers */
		DenseMap<AllocaInst *, bool> AtomicAllocas;

		Function * CDSFuncEntry;
		Function * CDSFuncExit;

		Function * CDSLoad[kNumberOfAccessSizes];
		Function * CDSStore[kNumberOfAccessSizes];
		Function * CDSVolatileLoad[kNumberOfAccessSizes];
		Function * CDSVolatileStore[kNumberOfAccessSizes];
		Function * CDSAtomicInit[kNumberOfAccessSizes];
		Function * CDSAtomicLoad[kNumberOfAccessSizes];
		Function * CDSAtomicStore[kNumberOfAccessSizes];
		Function * CDSAtomicRMW[AtomicRMWInst::LAST_BINOP + 1][kNumberOfAccessSizes];
		Function * CDSAtomicCAS_V1[kNumberOfAccessSizes];
		Function * CDSAtomicCAS_V2[kNumberOfAccessSizes];
		Function * CDSAtomicThreadFence;
		Function * MemmoveFn, * MemcpyFn, * MemsetFn;
		// Function * CDSCtorFunction;

		std::vector<StringRef> AtomicFuncNames;
		std::vector<StringRef> PartialAtomicFuncNames;

		/* globals of this module that an atomic instruction accesses */
		SmallPtrSet<GlobalVariable *, 16> AtomicGlobals;
		bool storeMayTargetAtomic(StoreInst *SI);
	};
}

void CDSPass::initializeCallbacks(Module &M) {
	LLVMContext &Ctx = M.getContext();
	AttributeList Attr;
	Attr = Attr.addFnAttribute(Ctx, Attribute::NoUnwind);

	Type * Int1Ty = Type::getInt1Ty(Ctx);
	Type * Int32Ty = Type::getInt32Ty(Ctx);
	OrdTy = Type::getInt32Ty(Ctx);

	Int8PtrTy  = PointerType::getUnqual(Ctx);
	Int16PtrTy = Int8PtrTy;
	Int32PtrTy = Int8PtrTy;
	Int64PtrTy = Int8PtrTy;

	VoidTy = Type::getVoidTy(Ctx);

	CDSFuncEntry = checkCDSPassInterfaceFunction(
						M.getOrInsertFunction("cds_func_entry", 
                                  Attr, VoidTy, Int8PtrTy).getCallee());
	CDSFuncExit = checkCDSPassInterfaceFunction(
						M.getOrInsertFunction("cds_func_exit", 
                                  Attr, VoidTy, Int8PtrTy).getCallee());

	// Get the function to call from our untime library.
	for (unsigned i = 0; i < kNumberOfAccessSizes; i++) {
		const unsigned ByteSize = 1U << i;
		const unsigned BitSize = ByteSize * 8;

		std::string ByteSizeStr = utostr(ByteSize);
		std::string BitSizeStr = utostr(BitSize);

		Type *Ty = Type::getIntNTy(Ctx, BitSize);
		Type *PtrTy = Int8PtrTy;

		// uint8_t cds_atomic_load8 (void * obj, int atomic_index)
		// void cds_atomic_store8 (void * obj, int atomic_index, uint8_t val)
		SmallString<32> LoadName("cds_load" + BitSizeStr);
		SmallString<32> StoreName("cds_store" + BitSizeStr);
		SmallString<32> VolatileLoadName("cds_volatile_load" + BitSizeStr);
		SmallString<32> VolatileStoreName("cds_volatile_store" + BitSizeStr);
		SmallString<32> AtomicInitName("cds_atomic_init" + BitSizeStr);
		SmallString<32> AtomicLoadName("cds_atomic_load" + BitSizeStr);
		SmallString<32> AtomicStoreName("cds_atomic_store" + BitSizeStr);

		CDSLoad[i]  = checkCDSPassInterfaceFunction(
                                                M.getOrInsertFunction(LoadName, Attr, VoidTy, Int8PtrTy).getCallee());
		CDSStore[i] = checkCDSPassInterfaceFunction(
                                                M.getOrInsertFunction(StoreName, Attr, VoidTy, Int8PtrTy).getCallee());
		CDSVolatileLoad[i]  = checkCDSPassInterfaceFunction(
								M.getOrInsertFunction(VolatileLoadName,
                                      Attr, Ty, PtrTy, Int8PtrTy).getCallee());
		CDSVolatileStore[i] = checkCDSPassInterfaceFunction(
								M.getOrInsertFunction(VolatileStoreName, 
                                      Attr, VoidTy, PtrTy, Ty, Int8PtrTy).getCallee());
		CDSAtomicInit[i] = checkCDSPassInterfaceFunction(
							M.getOrInsertFunction(AtomicInitName, 
                                    Attr, VoidTy, PtrTy, Ty, Int8PtrTy).getCallee());
		CDSAtomicLoad[i]  = checkCDSPassInterfaceFunction(
								M.getOrInsertFunction(AtomicLoadName, 
                                      Attr, Ty, PtrTy, OrdTy, Int8PtrTy).getCallee());
		CDSAtomicStore[i] = checkCDSPassInterfaceFunction(
								M.getOrInsertFunction(AtomicStoreName, 
                                      Attr, VoidTy, PtrTy, Ty, OrdTy, Int8PtrTy).getCallee());

		for (unsigned op = AtomicRMWInst::FIRST_BINOP;
			op <= AtomicRMWInst::LAST_BINOP; ++op) {
			CDSAtomicRMW[op][i] = nullptr;
			std::string NamePart;

			if (op == AtomicRMWInst::Xchg)
				NamePart = "_exchange";
			else if (op == AtomicRMWInst::Add) 
				NamePart = "_fetch_add";
			else if (op == AtomicRMWInst::Sub)
				NamePart = "_fetch_sub";
			else if (op == AtomicRMWInst::And)
				NamePart = "_fetch_and";
			else if (op == AtomicRMWInst::Or)
				NamePart = "_fetch_or";
			else if (op == AtomicRMWInst::Xor)
				NamePart = "_fetch_xor";
			else if (op == AtomicRMWInst::Nand)
				NamePart = "_fetch_nand";
			else if (op == AtomicRMWInst::Max)
				NamePart = "_fetch_max";
			else if (op == AtomicRMWInst::Min)
				NamePart = "_fetch_min";
			else if (op == AtomicRMWInst::UMax)
				NamePart = "_fetch_umax";
			else if (op == AtomicRMWInst::UMin)
				NamePart = "_fetch_umin";
			else
				continue;

			SmallString<32> AtomicRMWName("cds_atomic" + NamePart + BitSizeStr);
			CDSAtomicRMW[op][i] = checkCDSPassInterfaceFunction(
									M.getOrInsertFunction(AtomicRMWName, 
                                        Attr, Ty, PtrTy, Ty, OrdTy, Int8PtrTy).getCallee());
		}

		// only supportes strong version
		SmallString<32> AtomicCASName_V1("cds_atomic_compare_exchange" + BitSizeStr + "_v1");
		SmallString<32> AtomicCASName_V2("cds_atomic_compare_exchange" + BitSizeStr + "_v2");
		CDSAtomicCAS_V1[i] = checkCDSPassInterfaceFunction(
								M.getOrInsertFunction(AtomicCASName_V1, 
                                      Attr, Ty, PtrTy, Ty, Ty, OrdTy, OrdTy, Int8PtrTy).getCallee());
		CDSAtomicCAS_V2[i] = checkCDSPassInterfaceFunction(
								M.getOrInsertFunction(AtomicCASName_V2, 
                                      Attr, Int1Ty, PtrTy, PtrTy, Ty, OrdTy, OrdTy, Int8PtrTy).getCallee());
	}

	CDSAtomicThreadFence = checkCDSPassInterfaceFunction(
                                                       M.getOrInsertFunction("cds_atomic_thread_fence", Attr, VoidTy, OrdTy, Int8PtrTy).getCallee());

	MemmoveFn = checkCDSPassInterfaceFunction(
					M.getOrInsertFunction("memmove", Attr, Int8PtrTy, Int8PtrTy,
                                Int8PtrTy, IntPtrTy).getCallee());
	MemcpyFn = checkCDSPassInterfaceFunction(
					M.getOrInsertFunction("memcpy", Attr, Int8PtrTy, Int8PtrTy,
                                Int8PtrTy, IntPtrTy).getCallee());
	MemsetFn = checkCDSPassInterfaceFunction(
					M.getOrInsertFunction("memset", Attr, Int8PtrTy, Int8PtrTy,
                                Int32Ty, IntPtrTy).getCallee());
}

bool CDSPass::doInitialization(Module &M) {
	const DataLayout &DL = M.getDataLayout();
	IntPtrTy = DL.getIntPtrType(M.getContext());
	
	// createSanitizerCtorAndInitFunctions is defined in "llvm/Transforms/Utils/ModuleUtils.h"
	// We do not support it yet
	/*
	std::tie(CDSCtorFunction, std::ignore) = createSanitizerCtorAndInitFunctions(
			M, kCDSModuleCtorName, kCDSInitName, {}, {});

	appendToGlobalCtors(M, CDSCtorFunction, 0);
	*/

	AtomicFuncNames = 
	{
		"atomic_init", "atomic_load", "atomic_store", 
		"atomic_fetch_", "atomic_exchange", "atomic_compare_exchange_"
	};

	PartialAtomicFuncNames = 
	{ 
		"load", "store", "fetch", "exchange", "compare_exchange_" 
	};

	/* before any function is instrumented: atomics become calls */
	for (Function &F : M)
		for (Instruction &I : instructions(F)) {
			Value *Ptr = NULL;
			if (LoadInst *LI = dyn_cast<LoadInst>(&I))
				Ptr = LI->isAtomic() ? LI->getPointerOperand() : NULL;
			else if (StoreInst *SI = dyn_cast<StoreInst>(&I))
				Ptr = SI->isAtomic() ? SI->getPointerOperand() : NULL;
			else if (AtomicRMWInst *R = dyn_cast<AtomicRMWInst>(&I))
				Ptr = R->getPointerOperand();
			else if (AtomicCmpXchgInst *C = dyn_cast<AtomicCmpXchgInst>(&I))
				Ptr = C->getPointerOperand();
			if (Ptr)
				if (GlobalVariable *GV = dyn_cast<GlobalVariable>(getUnderlyingObject(Ptr)))
					AtomicGlobals.insert(GV);
		}

	return true;
}

static bool isVtableAccess(Instruction *I) {
	if (MDNode *Tag = I->getMetadata(LLVMContext::MD_tbaa))
		return Tag->isTBAAVtableAccess();
	return false;
}

// Do not instrument known races/"benign races" that come from compiler
// instrumentatin. The user has no way of suppressing them.
static bool shouldInstrumentReadWriteFromAddress(const Module *M, Value *Addr) {
	// Peel off GEPs and BitCasts.
	Addr = Addr->stripInBoundsOffsets();

	if (GlobalVariable *GV = dyn_cast<GlobalVariable>(Addr)) {
		if (GV->hasSection()) {
			StringRef SectionName = GV->getSection();
			// Check if the global is in the PGO counters section.
			auto OF = M->getTargetTriple().getObjectFormat();
			if (SectionName.ends_with(
			      getInstrProfSectionName(IPSK_cnts, OF, /*AddSegmentInfo=*/false)))
				return false;
		}

		// Check if the global is private gcov data.
		if (GV->getName().starts_with("__llvm_gcov") ||
		GV->getName().starts_with("__llvm_gcda"))
		return false;
	}

	// Do not instrument acesses from different address spaces; we cannot deal
	// with them.
	if (Addr) {
		Type *PtrTy = cast<PointerType>(Addr->getType()->getScalarType());
		if (PtrTy->getPointerAddressSpace() != 0)
			return false;
	}

	return true;
}

bool CDSPass::addrPointsToConstantData(Value *Addr) {
	// If this is a GEP, just analyze its pointer operand.
	if (GetElementPtrInst *GEP = dyn_cast<GetElementPtrInst>(Addr))
		Addr = GEP->getPointerOperand();

	if (GlobalVariable *GV = dyn_cast<GlobalVariable>(Addr)) {
		if (GV->isConstant()) {
			// Reads from constant globals can not race with any writes.
			NumOmittedReadsFromConstantGlobals++;
			return true;
		}
	} else if (LoadInst *L = dyn_cast<LoadInst>(Addr)) {
		if (isVtableAccess(L)) {
			// Reads from a vtable pointer can not race with any writes.
			NumOmittedReadsFromVtable++;
			return true;
		}
	}
	return false;
}

bool CDSPass::shouldInstrumentBeforeAtomics(Instruction * Inst) {
	if (LoadInst *LI = dyn_cast<LoadInst>(Inst)) {
		AtomicOrdering ordering = LI->getOrdering();
		if ( isAtLeastOrStrongerThan(ordering, AtomicOrdering::Acquire) )
			return true;
	} else if (StoreInst *SI = dyn_cast<StoreInst>(Inst)) {
		AtomicOrdering ordering = SI->getOrdering();
		if ( isAtLeastOrStrongerThan(ordering, AtomicOrdering::Acquire) )
			return true;
	} else if (AtomicRMWInst *RMWI = dyn_cast<AtomicRMWInst>(Inst)) {
		AtomicOrdering ordering = RMWI->getOrdering();
		if ( isAtLeastOrStrongerThan(ordering, AtomicOrdering::Acquire) )
			return true;
	} else if (AtomicCmpXchgInst *CASI = dyn_cast<AtomicCmpXchgInst>(Inst)) {
		AtomicOrdering ordering = CASI->getSuccessOrdering();
		if ( isAtLeastOrStrongerThan(ordering, AtomicOrdering::Acquire) )
			return true;
	} else if (FenceInst *FI = dyn_cast<FenceInst>(Inst)) {
		AtomicOrdering ordering = FI->getOrdering();
		if ( isAtLeastOrStrongerThan(ordering, AtomicOrdering::Acquire) )
			return true;
	}

	return false;
}

void CDSPass::chooseInstructionsToInstrument(
	SmallVectorImpl<Instruction *> &Local, SmallVectorImpl<Instruction *> &All,
	const DataLayout &DL) {
	SmallPtrSet<Value*, 8> WriteTargets;
	// Iterate from the end.
	for (Instruction *I : reverse(Local)) {
		if (StoreInst *Store = dyn_cast<StoreInst>(I)) {
			Value *Addr = Store->getPointerOperand();
			if (!shouldInstrumentReadWriteFromAddress(I->getModule(), Addr))
				continue;
			WriteTargets.insert(Addr);
		} else {
			LoadInst *Load = cast<LoadInst>(I);
			Value *Addr = Load->getPointerOperand();
			if (!shouldInstrumentReadWriteFromAddress(I->getModule(), Addr))
				continue;
			if (WriteTargets.count(Addr)) {
				// We will write to this temp, so no reason to analyze the read.
				NumOmittedReadsBeforeWrite++;
				continue;
			}
			if (addrPointsToConstantData(Addr)) {
				// Addr points to some constant data -- it can not race with any writes.
				continue;
			}
		}
		Value *Addr = isa<StoreInst>(*I)
			? cast<StoreInst>(I)->getPointerOperand()
			: cast<LoadInst>(I)->getPointerOperand();
		// Ask whether the stack object escapes, not the address of this access:
		// a GEP to a field is usually used only by the access itself, so it is
		// "not captured" even when the alloca it points into is published to
		// other threads.  Skipping such stores is not just a missed race for
		// C11Tester: an atomic load of the field in another thread then cannot
		// see the plain store and reads a stale atomic write instead.
		Value *Obj = getUnderlyingObject(Addr);
		if (isa<AllocaInst>(Obj) && !PointerMayBeCaptured(Obj, true) &&
				!(isa<StoreInst>(I) &&
				  allocaMayBeAccessedAtomically(cast<AllocaInst>(Obj)))) {
			// The variable is addressable but not captured, so it cannot be
			// referenced from a different thread and participate in a data race
			// (see llvm/Analysis/CaptureTracking.h for details).
			// Stores to a stack atomic (atomic_init) are kept: the runtime
			// learns of plain writes to an atomic location only from them,
			// and the slot's model history from an earlier call or loop
			// iteration would otherwise be what its atomic loads read.
			NumOmittedNonCaptured++;
			continue;
		}
		All.push_back(I);
	}
	Local.clear();
}

static bool tbaaNameMayBeAtomic(const Metadata *MD)
{
	const MDNode *N = dyn_cast_or_null<MDNode>(MD);
	if (!N || N->getNumOperands() < 1)
		return true;
	const MDString *S = dyn_cast<MDString>(N->getOperand(0));
	if (!S)
		return true;
	StringRef Name = S->getString();
	/* C's _Atomic types get char's type; C++'s std::atomic<T> and
	 * std::__atomic_base<T> are base types of their members' accesses */
	return Name == "omnipotent char" || Name.contains_insensitive("atomic");
}

/* With -cds-instrument-plain=false: may the plain store write a location
 * that is also accessed atomically?  It must then still be reported, or
 * atomic loads of it read stale model history (atomic_init is a plain
 * store).  Known from the object (a stack or global object that atomic
 * instructions access) or from the TBAA type; a store without TBAA
 * (-O0) is kept. */
bool CDSPass::storeMayTargetAtomic(StoreInst *SI)
{
	Value *Obj = getUnderlyingObject(SI->getPointerOperand());
	if (AllocaInst *AI = dyn_cast<AllocaInst>(Obj))
		if (allocaMayBeAccessedAtomically(AI))
			return true;
	if (GlobalVariable *GV = dyn_cast<GlobalVariable>(Obj))
		if (AtomicGlobals.count(GV))
			return true;
	MDNode *T = SI->getMetadata(LLVMContext::MD_tbaa);
	if (!T || T->getNumOperands() < 2)
		return true;
	if (isa<MDString>(T->getOperand(0)))	/* old scalar format */
		return tbaaNameMayBeAtomic(T);
	return tbaaNameMayBeAtomic(T->getOperand(0)) || tbaaNameMayBeAtomic(T->getOperand(1));
}

/* May the stack object be accessed by an atomic operation?  True if a
 * pointer derived from it is used by an atomic or volatile access, or is
 * passed to a call (the callee may access it atomically). */
bool CDSPass::allocaMayBeAccessedAtomically(AllocaInst *AI) {
	auto It = AtomicAllocas.find(AI);
	if (It != AtomicAllocas.end())
		return It->second;
	bool R = false;
	SmallPtrSet<Value *, 16> Seen;
	SmallVector<Value *, 16> W;
	W.push_back(AI);
	Seen.insert(AI);
	while (!W.empty() && !R) {
		Value *V = W.pop_back_val();
		for (User *U : V->users()) {
			if (isa<GetElementPtrInst>(U) || isa<CastInst>(U) || isa<PHINode>(U) ||
					isa<SelectInst>(U)) {
				if (Seen.insert(U).second)
					W.push_back(U);
			} else if (LoadInst *LI = dyn_cast<LoadInst>(U)) {
				R |= LI->isAtomic() || LI->isVolatile();
			} else if (StoreInst *SI = dyn_cast<StoreInst>(U)) {
				R |= SI->isAtomic() || SI->isVolatile() || SI->getValueOperand() == V;
			} else if (isa<AtomicRMWInst>(U) || isa<AtomicCmpXchgInst>(U)) {
				R = true;
			} else if (CallBase *CB = dyn_cast<CallBase>(U)) {
				if (isa<DbgInfoIntrinsic>(CB) || isa<MemIntrinsic>(CB) ||
						CB->isLifetimeStartOrEnd())
					continue;
				R = true;
			}
			if (R)
				break;
		}
	}
	AtomicAllocas[AI] = R;
	return R;
}

/* Not implemented
void CDSPass::InsertRuntimeIgnores(Function &F) {
	IRBuilder<> IRB(F.getEntryBlock().getFirstNonPHI());
	IRB.CreateCall(CDSIgnoreBegin);
	EscapeEnumerator EE(F, "cds_ignore_cleanup", ClHandleCxxExceptions);
	while (IRBuilder<> *AtExit = EE.Next()) {
		AtExit->CreateCall(CDSIgnoreEnd);
	}
}*/

/* Plain (non-atomic) loads and stores mostly feed the race detector.
 * Compute-heavy code (numeric kernels, parsers) that does not share data
 * across threads can be compiled with -mllvm -cds-instrument-plain=false
 * to skip them; its atomics are still instrumented, and so are the plain
 * stores that may write atomics (storeMayTargetAtomic) and the memory
 * intrinsics. */
static cl::opt<bool> ClInstrumentPlain("cds-instrument-plain", cl::init(true),
	cl::desc("Instrument non-atomic loads and stores for race detection"), cl::Hidden);

bool CDSPass::runOnFunction(Function &F) {
	initializeCallbacks( *F.getParent() );
	SmallVector<Instruction*, 8> AllLoadsAndStores;
	SmallVector<Instruction*, 8> LocalLoadsAndStores;
	SmallVector<Instruction*, 8> VolatileLoadsAndStores;
	SmallVector<Instruction*, 8> AtomicAccesses;
	SmallVector<Instruction*, 8> MemIntrinCalls;

	AtomicAllocas.clear();
	bool Res = false;
	bool HasAtomic = false;
	bool HasVolatile = false;
	const DataLayout &DL = F.getParent()->getDataLayout();

	for (auto &BB : F) {
		for (auto &Inst : BB) {
			if ( (&Inst)->isAtomic() ) {
				AtomicAccesses.push_back(&Inst);
				HasAtomic = true;

				if (shouldInstrumentBeforeAtomics(&Inst)) {
					chooseInstructionsToInstrument(LocalLoadsAndStores, AllLoadsAndStores,
						DL);
				}
			} else if (isa<LoadInst>(Inst) || isa<StoreInst>(Inst)) {
				LoadInst *LI = dyn_cast<LoadInst>(&Inst);
				StoreInst *SI = dyn_cast<StoreInst>(&Inst);
				bool isVolatile = ( LI ? LI->isVolatile() : SI->isVolatile() );

				if (isVolatile) {
					VolatileLoadsAndStores.push_back(&Inst);
					HasVolatile = true;
				} else
					LocalLoadsAndStores.push_back(&Inst);
			} else if (isa<CallInst>(Inst) || isa<InvokeInst>(Inst)) {
				if (isa<MemIntrinsic>(Inst))
					MemIntrinCalls.push_back(&Inst);

				/*if (CallInst *CI = dyn_cast<CallInst>(&Inst))
					maybeMarkSanitizerLibraryCallNoBuiltin(CI, TLI);
				*/

				chooseInstructionsToInstrument(LocalLoadsAndStores, AllLoadsAndStores,
					DL);
			}
		}

		chooseInstructionsToInstrument(LocalLoadsAndStores, AllLoadsAndStores, DL);
	}

	/* Without plain instrumentation, keep the stores that may write
	 * atomics, and the memory intrinsics (they may initialise atomics too;
	 * all but small ones become calls to memset/memcpy, which libmodel
	 * interposes anyway). */
	if (!ClInstrumentPlain)
		erase_if(AllLoadsAndStores, [&](Instruction *I) {
			StoreInst *SI = dyn_cast<StoreInst>(I);
			return !SI || !storeMayTargetAtomic(SI);
		});
	for (auto Inst : AllLoadsAndStores) {
		Res |= instrumentLoadOrStore(Inst, DL);
	}

	for (auto Inst : VolatileLoadsAndStores) {
		Res |= instrumentVolatile(Inst, DL);
	}

	for (auto Inst : AtomicAccesses) {
		Res |= instrumentAtomic(Inst, DL);
	}

	for (auto Inst : MemIntrinCalls) {
		Res |= instrumentMemIntrinsic(Inst);
	}

	// Instrument function entry and exit for functions containing atomics or volatiles
	if (Res && ( HasAtomic || HasVolatile) ) {
		IRBuilder<> IRB(&F.getEntryBlock(), F.getEntryBlock().getFirstNonPHIIt());
		/* Unused for now
		Value *ReturnAddress = IRB.CreateCall(
			Intrinsic::getDeclaration(F.getParent(), Intrinsic::returnaddress),
			IRB.getInt32(0));
		*/

		Value * FuncName = IRB.CreateGlobalString(F.getName());
		IRB.CreateCall(CDSFuncEntry, FuncName);

		EscapeEnumerator EE(F, "cds_cleanup", true);
		while (IRBuilder<> *AtExit = EE.Next()) {
		  AtExit->CreateCall(CDSFuncExit, FuncName);
		}

		Res = true;
	}

	return Res;
}

bool CDSPass::instrumentLoadOrStore(Instruction *I,
									const DataLayout &DL) {
	IRBuilder<> IRB(I);
	bool IsWrite = isa<StoreInst>(*I);
	Value *Addr = IsWrite
		? cast<StoreInst>(I)->getPointerOperand()
		: cast<LoadInst>(I)->getPointerOperand();

	// swifterror memory addresses are mem2reg promoted by instruction selection.
	// As such they cannot have regular uses like an instrumentation function and
	// it makes no sense to track them as memory.
	if (Addr->isSwiftError())
		return false;

	Type *AccTy = IsWrite ? cast<StoreInst>(I)->getValueOperand()->getType()
	                      : I->getType();
	if (!AccTy->isSized() || AccTy->isScalableTy())
		return false;
	int Idx = getMemoryAccessFuncIndex(AccTy, DL);

	if (IsWrite && isVtableAccess(I)) {
		/* TODO
		LLVM_DEBUG(dbgs() << "	VPTR : " << *I << "\n");
		Value *StoredValue = cast<StoreInst>(I)->getValueOperand();
		// StoredValue may be a vector type if we are storing several vptrs at once.
		// In this case, just take the first element of the vector since this is
		// enough to find vptr races.
		if (isa<VectorType>(StoredValue->getType()))
			StoredValue = IRB.CreateExtractElement(
					StoredValue, ConstantInt::get(IRB.getInt32Ty(), 0));
		if (StoredValue->getType()->isIntegerTy())
			StoredValue = IRB.CreateIntToPtr(StoredValue, IRB.getInt8PtrTy());
		// Call TsanVptrUpdate.
		IRB.CreateCall(TsanVptrUpdate,
						{IRB.CreatePointerCast(Addr, IRB.getInt8PtrTy()),
							IRB.CreatePointerCast(StoredValue, IRB.getInt8PtrTy())});
		NumInstrumentedVtableWrites++;
		*/
		return true;
	}

	if (!IsWrite && isVtableAccess(I)) {
		/* TODO
		IRB.CreateCall(TsanVptrLoad,
						 IRB.CreatePointerCast(Addr, IRB.getInt8PtrTy()));
		NumInstrumentedVtableReads++;
		*/
		return true;
	}

	// TODO: unaligned reads and writes
	if (Idx >= 0) {
		FunctionCallee OnAccessFunc = IsWrite ? CDSStore[Idx] : CDSLoad[Idx];
		IRB.CreateCall(OnAccessFunc, IRB.CreatePointerCast(Addr, IRB.getPtrTy()));
	} else {
		/* Other sizes (vectors of 16 bytes or more from the vectorizers,
		 * odd-sized aggregates): one call per 8, 4, 2 or 1 bytes.  A
		 * store must not go unreported: it may overwrite atomics, whose
		 * loads would then read stale model history. */
		uint64_t Size = DL.getTypeStoreSize(AccTy).getFixedValue();
		for (uint64_t Off = 0; Off < Size;) {
			unsigned K = Size - Off >= 8 ? 3 : Size - Off >= 4 ? 2 : Size - Off >= 2 ? 1 : 0;
			Value *P = Off ? IRB.CreateConstInBoundsGEP1_64(IRB.getInt8Ty(), Addr, Off) : Addr;
			IRB.CreateCall(IsWrite ? CDSStore[K] : CDSLoad[K], P);
			Off += 1U << K;
		}
	}
	if (IsWrite) NumInstrumentedWrites++;
	else         NumInstrumentedReads++;
	return true;
}

bool CDSPass::instrumentVolatile(Instruction * I, const DataLayout &DL) {
	IRBuilder<> IRB(I);
	Value *position = getPosition(I, IRB);

	if (LoadInst *LI = dyn_cast<LoadInst>(I)) {
		Value *Addr = LI->getPointerOperand();
		Type *OrigTy = LI->getType();
		int Idx=getMemoryAccessFuncIndex(OrigTy, DL);
		if (Idx < 0 || !isIntOrPtrOrFP(OrigTy))
			return false;
		Value *Args[] = {Addr, position};

		Value *C = IRB.CreateCall(CDSVolatileLoad[Idx], Args);
		Value *Cast = IRB.CreateBitOrPointerCast(C, OrigTy);
		I->replaceAllUsesWith(Cast);
		I->eraseFromParent();
	} else if (StoreInst *SI = dyn_cast<StoreInst>(I)) {
		Value *Addr = SI->getPointerOperand();
		Type *OrigTy = SI->getValueOperand()->getType();
		int Idx=getMemoryAccessFuncIndex(OrigTy, DL);
		if (Idx < 0 || !isIntOrPtrOrFP(OrigTy))
			return false;
		Type *Ty = Type::getIntNTy(IRB.getContext(), 8U << Idx);
		Value *Args[] = {Addr,
					  IRB.CreateBitOrPointerCast(SI->getValueOperand(), Ty),
					  position};
		CallInst *C = CallInst::Create(CDSVolatileStore[Idx], Args);
		ReplaceInstWithInst(I, C);
	} else {
		return false;
	}

	return true;
}

bool CDSPass::instrumentMemIntrinsic(Instruction *I) {
	IRBuilder<> IRB(I);
	if (MemSetInst *M = dyn_cast<MemSetInst>(I)) {
		IRB.CreateCall(
			MemsetFn,
			{IRB.CreatePointerCast(M->getArgOperand(0), IRB.getPtrTy()),
			 IRB.CreateIntCast(M->getArgOperand(1), IRB.getInt32Ty(), false),
			 IRB.CreateIntCast(M->getArgOperand(2), IntPtrTy, false)});
		I->eraseFromParent();
	} else if (MemTransferInst *M = dyn_cast<MemTransferInst>(I)) {
		IRB.CreateCall(
			isa<MemCpyInst>(M) ? MemcpyFn : MemmoveFn,
			{IRB.CreatePointerCast(M->getArgOperand(0), IRB.getPtrTy()),
			 IRB.CreatePointerCast(M->getArgOperand(1), IRB.getPtrTy()),
			 IRB.CreateIntCast(M->getArgOperand(2), IntPtrTy, false)});
		I->eraseFromParent();
	}
	return false;
}

bool CDSPass::instrumentAtomic(Instruction * I, const DataLayout &DL) {
	IRBuilder<> IRB(I);

	if (LoadInst *LI = dyn_cast<LoadInst>(I)) {
		Value *Addr = LI->getPointerOperand();
		Type *OrigTy = LI->getType();
		int Idx=getMemoryAccessFuncIndex(OrigTy, DL);
		if (Idx < 0 || !isIntOrPtrOrFP(OrigTy))
			return false;

		Value *position = getPosition(I, IRB);
		int atomic_order_index = getAtomicOrderIndex(LI->getOrdering());
		Value *order = ConstantInt::get(OrdTy, atomic_order_index);
		Value *Args[] = {Addr, order, position};
		Value *C = IRB.CreateCall(CDSAtomicLoad[Idx], Args);
		LI->replaceAllUsesWith(IRB.CreateBitOrPointerCast(C, OrigTy));
		LI->eraseFromParent();
	} else if (StoreInst *SI = dyn_cast<StoreInst>(I)) {
		Value *Addr = SI->getPointerOperand();
		Type *OrigTy = SI->getValueOperand()->getType();
		int Idx=getMemoryAccessFuncIndex(OrigTy, DL);
		if (Idx < 0 || !isIntOrPtrOrFP(OrigTy))
			return false;

		Value *position = getPosition(I, IRB);
		Type *Ty = Type::getIntNTy(IRB.getContext(), 8U << Idx);
		int atomic_order_index = getAtomicOrderIndex(SI->getOrdering());
		Value *val = IRB.CreateBitOrPointerCast(SI->getValueOperand(), Ty);
		Value *order = ConstantInt::get(OrdTy, atomic_order_index);
		Value *Args[] = {Addr, val, order, position};
		IRB.CreateCall(CDSAtomicStore[Idx], Args);
		SI->eraseFromParent();
	} else if (AtomicRMWInst *RMWI = dyn_cast<AtomicRMWInst>(I)) {
		Value *Addr = RMWI->getPointerOperand();
		Type *OrigTy = RMWI->getType();
		int Idx=getMemoryAccessFuncIndex(OrigTy, DL);
		if (Idx < 0 || !isIntOrPtrOrFP(OrigTy))
			return false;
		Function *F = CDSAtomicRMW[RMWI->getOperation()][Idx];
		// Only xchg may operate on non-integers; other unsupported ops
		// (floating-point ops, ...) are left native.
		if (!F || (!OrigTy->isIntegerTy() && RMWI->getOperation() != AtomicRMWInst::Xchg))
			return false;

		Value *position = getPosition(I, IRB);
		Type *Ty = Type::getIntNTy(IRB.getContext(), 8U << Idx);
		int atomic_order_index = getAtomicOrderIndex(RMWI->getOrdering());
		Value *val = IRB.CreateBitOrPointerCast(RMWI->getValOperand(), Ty);
		Value *order = ConstantInt::get(OrdTy, atomic_order_index);
		Value *Args[] = {Addr, val, order, position};
		Value *C = IRB.CreateCall(F, Args);
		RMWI->replaceAllUsesWith(IRB.CreateBitOrPointerCast(C, OrigTy));
		RMWI->eraseFromParent();
	} else if (AtomicCmpXchgInst *CASI = dyn_cast<AtomicCmpXchgInst>(I)) {
		IRBuilder<> IRB(CASI);

		Value *Addr = CASI->getPointerOperand();
		Type *OrigTy = CASI->getNewValOperand()->getType();
		int Idx=getMemoryAccessFuncIndex(OrigTy, DL);
		if (Idx < 0 || !isIntOrPtrOrFP(OrigTy))
			return false;

		Value *position = getPosition(I, IRB);
		Type *Ty = Type::getIntNTy(IRB.getContext(), 8U << Idx);

		Value *CmpOperand = IRB.CreateBitOrPointerCast(CASI->getCompareOperand(), Ty);
		Value *NewOperand = IRB.CreateBitOrPointerCast(CASI->getNewValOperand(), Ty);

		int atomic_order_index_succ = getAtomicOrderIndex(CASI->getSuccessOrdering());
		int atomic_order_index_fail = getAtomicOrderIndex(CASI->getFailureOrdering());
		Value *order_succ = ConstantInt::get(OrdTy, atomic_order_index_succ);
		Value *order_fail = ConstantInt::get(OrdTy, atomic_order_index_fail);

		Value *Args[] = {Addr,
						 CmpOperand, NewOperand,
						 order_succ, order_fail, position};

		CallInst *funcInst = IRB.CreateCall(CDSAtomicCAS_V1[Idx], Args);
		Value *Success = IRB.CreateICmpEQ(funcInst, CmpOperand);

		Value *OldVal = IRB.CreateBitOrPointerCast(funcInst, OrigTy);

		Value *Res =
		  IRB.CreateInsertValue(UndefValue::get(CASI->getType()), OldVal, 0);
		Res = IRB.CreateInsertValue(Res, Success, 1);

		I->replaceAllUsesWith(Res);
		I->eraseFromParent();
	} else if (FenceInst *FI = dyn_cast<FenceInst>(I)) {
		// Signal fences (single-thread scope) need no instrumentation.
		if (FI->getSyncScopeID() == SyncScope::SingleThread)
			return false;
		Value *position = getPosition(I, IRB);
		int atomic_order_index = getAtomicOrderIndex(FI->getOrdering());
		Value *order = ConstantInt::get(OrdTy, atomic_order_index);
		Value *Args[] = {order, position};

		IRB.CreateCall(CDSAtomicThreadFence, Args);
		FI->eraseFromParent();
	} else {
		return false;
	}
	return true;
}

int CDSPass::getMemoryAccessFuncIndex(Type *OrigTy,
										const DataLayout &DL) {
	if (!OrigTy->isSized() || OrigTy->isScalableTy())
		return -1;
	uint32_t TypeSize = DL.getTypeStoreSizeInBits(OrigTy);
	if (TypeSize != 8  && TypeSize != 16 &&
		TypeSize != 32 && TypeSize != 64 && TypeSize != 128) {
		NumAccessesWithBadSize++;
		// Ignore all unusual sizes.
		return -1;
	}
	size_t Idx = llvm::countr_zero(TypeSize / 8);
	//assert(Idx < kNumberOfAccessSizes);
	if (Idx >= kNumberOfAccessSizes) {
		return -1;
	}
	return Idx;
}

/* ------------------------------------------------------------------ */
/* Spin loops (GenMC's spin-assume transformation).                     */
/*                                                                      */
/* A loop is a spin loop when an iteration has no effect: its blocks    */
/* contain only loads and side-effect-free instructions, and the values */
/* carried to the next iteration (header phis) do not depend on the     */
/* previous iteration.  Taking the backedge then re-executes the same   */
/* iteration with fresh loads, so the model checker may block the      */
/* thread there (assume false) and rely on revisits to make the loads   */
/* read values that exit the loop.  We call cds_spin_block() on every   */
/* backedge; the runtime blocks only in exhaustive (-g) mode, and only  */
/* if the thread made no atomic write in the iteration (cds_spin_start  */
/* at the header begins an iteration).                                  */
/* ------------------------------------------------------------------ */

static cl::opt<bool> ClSpinAssume("cds-spin-assume", cl::init(true),
	cl::desc("Mark side-effect-free loops for the spin-assume transformation"), cl::Hidden);

/* GenMC's condition on loop-carried state (SpinAssumePass): every header
 * phi must, through other phis, take only values read from memory: loads of
 * one location with one ordering; or, if the loop contains CASes, the old
 * value of such a CAS (or a load of its location), or its success flag (or
 * zero).  Then a failing iteration starts from a state that an earlier
 * iteration could also have read, and blocking it loses no behaviour.
 * Loads and CASes feeding a CAS's expected value must have the CAS's
 * (load) ordering, as in GenMC.
 *
 * With -cds-strict-cas-retry, stricter than GenMC: the expected value may
 * not be the old value of a CAS in the loop itself
 * (`r = x; while (!CAS(&x, &r, v));`).  A failed CAS hands the value it
 * read to the next iteration, whose CAS can then succeed: blocking the
 * thread there loses complete executions (GenMC's saver/spin-cas5 gives 3
 * only because a counter phi, which clang deletes at -O1, makes GenMC
 * refuse it; spin-cas2, the same loop without counter, gives GenMC's
 * reduced count), and leaves the thread blocked although its reads see
 * the latest writes (GenMC's --check-liveness reports a false
 * "non-terminating spinloop").  Off by default: GenMC reduces such loops
 * (mpmc-queue, linuxrwlocks, spin-cas2/4, weak-cas-loop, big0), and the
 * strict rule makes -g explore them unreduced. */
static cl::opt<bool> ClStrictCasRetry("cds-strict-cas-retry", cl::init(false),
	cl::desc("Do not treat a CAS retry loop that reuses the failed CAS's "
		 "value as a spin loop"), cl::Hidden);

static Value *stripCasts(Value *V)
{
	while (CastInst *C = dyn_cast<CastInst>(V))
		V = C->getOperand(0);
	return V;
}

/* Do A and B always hold the same pointer?  Identical instructions do only
 * if they compute it from their operands alone (GEPs, casts): two identical
 * loads can read different values (another thread's write, or a write of
 * this thread between them), so they are not the same pointer. */
static bool samePtr(Value *A, Value *B)
{
	A = A->stripPointerCasts();
	B = B->stripPointerCasts();
	if (A == B)
		return true;
	Instruction *IA = dyn_cast<Instruction>(A), *IB = dyn_cast<Instruction>(B);
	return IA && IB && IA->isIdenticalTo(IB) && !IA->mayReadOrWriteMemory() &&
		!isa<PHINode>(IA);
}

static AtomicCmpXchgInst *extractsFromCAS(Value *V, unsigned Idx)
{
	ExtractValueInst *E = dyn_cast<ExtractValueInst>(V);
	if (!E || E->getNumIndices() != 1 || *E->idx_begin() != Idx)
		return NULL;
	return dyn_cast<AtomicCmpXchgInst>(E->getAggregateOperand());
}

enum PhiRel { REL_LOAD, REL_CASCMP, REL_CASRES };

/* GenMC's areSameLoadOrdering: equal as far as the read part goes */
static bool sameLoadOrdering(AtomicOrdering A, AtomicOrdering B)
{
	auto rd = [](AtomicOrdering O) {
		if (O == AtomicOrdering::AcquireRelease)
			return AtomicOrdering::Acquire;
		if (O == AtomicOrdering::Release)
			return AtomicOrdering::Monotonic;
		return O;
	};
	return rd(A) == rd(B);
}

static bool phiRelated(PHINode *P, PhiRel Kind, ArrayRef<AtomicCmpXchgInst *> CASs,
		Value *&Ptr, int &Ord, SmallPtrSetImpl<PHINode *> &Seen)
{
	if (!Seen.insert(P).second)
		return true;
	auto atCAS = [&](Value *Q, AtomicOrdering O) {
		for (AtomicCmpXchgInst *C : CASs)
			if (samePtr(Q, C->getPointerOperand()) &&
					sameLoadOrdering(O, C->getSuccessOrdering()))
				return true;
		return false;
	};
	for (Value *V : P->incoming_values()) {
		V = stripCasts(V);
		if (isa<UndefValue>(V) || isa<PoisonValue>(V))
			continue;
		if (PHINode *Q = dyn_cast<PHINode>(V)) {
			if (!phiRelated(Q, Kind, CASs, Ptr, Ord, Seen))
				return false;
			continue;
		}
		switch (Kind) {
		case REL_LOAD: {
			LoadInst *LI = dyn_cast<LoadInst>(V);
			if (!LI)
				return false;
			if (Ptr && !samePtr(LI->getPointerOperand(), Ptr))
				return false;
			if (Ord >= 0 && Ord != (int)LI->getOrdering())
				return false;
			Ptr = LI->getPointerOperand();
			Ord = (int)LI->getOrdering();
			break;
		}
		case REL_CASCMP:
			if (LoadInst *LI = dyn_cast<LoadInst>(V)) {
				if (!atCAS(LI->getPointerOperand(), LI->getOrdering()))
					return false;
			} else if (AtomicCmpXchgInst *C = extractsFromCAS(V, 0)) {
				if ((ClStrictCasRetry && is_contained(CASs, C)) ||
						!atCAS(C->getPointerOperand(), C->getSuccessOrdering()))
					return false;
			} else {
				return false;
			}
			break;
		case REL_CASRES:
			if (ConstantInt *CI = dyn_cast<ConstantInt>(V)) {
				if (!CI->isZero())
					return false;
			} else if (AtomicCmpXchgInst *C = extractsFromCAS(V, 1)) {
				if (!atCAS(C->getPointerOperand(), C->getSuccessOrdering()))
					return false;
			} else {
				return false;
			}
			break;
		}
	}
	return true;
}

/* GenMC's LoopJumpThreadingPass: in `while (!ok) ok = x;` the header phi
 * starts at a constant on which the header's exit test always enters the
 * body.  The loop is then a do-while whose header test was peeled for the
 * first iteration: send the preheader straight to the body, which becomes
 * the header, and the old header becomes the latch.  Without it the
 * backedge is taken on every iteration, before the exit test, and the
 * spin block on it would stop the thread even when the loop is about to
 * exit.  (Loop rotation used to do this for us; we turn it off.)
 *
 * Checked here: the exit test is `icmp P, K` used only by the branch; the
 * header holds nothing but phis, the test and the branch (so skipping it
 * once skips no effect); no header phi is used in the body (their entry
 * values disappear); the body block has the header as its only
 * predecessor and no phis. */
static bool constEntryEntersBody(Loop *L, PHINode *P, Value *V)
{
	BasicBlock *Pre = L->getLoopPredecessor(), *H = L->getHeader();
	ConstantInt *C = dyn_cast<ConstantInt>(V);
	if (!C || !Pre || P->getParent() != H)
		return false;
	int i = P->getBasicBlockIndex(Pre);
	if (i < 0 || P->getIncomingValue(i) != V)
		return false;
	BranchInst *BI = dyn_cast<BranchInst>(H->getTerminator());
	if (!BI || !BI->isConditional())
		return false;
	ICmpInst *Cmp = dyn_cast<ICmpInst>(BI->getCondition());
	if (!Cmp || Cmp->getParent() != H || !Cmp->hasOneUse())
		return false;
	ConstantInt *K;
	bool phiLeft;
	if (Cmp->getOperand(0) == P && (K = dyn_cast<ConstantInt>(Cmp->getOperand(1))))
		phiLeft = true;
	else if (Cmp->getOperand(1) == P && (K = dyn_cast<ConstantInt>(Cmp->getOperand(0))))
		phiLeft = false;
	else
		return false;
	bool r = phiLeft ? ICmpInst::compare(C->getValue(), K->getValue(), Cmp->getPredicate())
		: ICmpInst::compare(K->getValue(), C->getValue(), Cmp->getPredicate());
	BasicBlock *Taken = BI->getSuccessor(r ? 0 : 1);
	if (!L->contains(Taken) || Taken == H)
		return false;
	for (User *U : P->users()) {
		Instruction *I = dyn_cast<Instruction>(U);
		if (!I || (I != Cmp && !(isa<PHINode>(I) && I->getParent() == H)))
			if (!I || L->contains(I->getParent()))
				return false;
	}
	return true;
}

static bool invertConstEntryLoop(Loop *L)
{
	BasicBlock *Pre = L->getLoopPredecessor(), *H = L->getHeader();
	if (!Pre || !isa<PHINode>(H->begin()))
		return false;
	BranchInst *PBI = dyn_cast<BranchInst>(Pre->getTerminator());
	BranchInst *BI = dyn_cast<BranchInst>(H->getTerminator());
	if (!PBI || !BI || !BI->isConditional())
		return false;
	PHINode *Crit = NULL;
	for (PHINode &P : H->phis()) {
		int i = P.getBasicBlockIndex(Pre);
		if (i >= 0 && constEntryEntersBody(L, &P, P.getIncomingValue(i))) {
			Crit = &P;
			break;
		}
	}
	if (!Crit)
		return false;
	for (Instruction &I : *H)
		if (!isa<PHINode>(I) && &I != BI->getCondition() && &I != BI &&
				!isa<DbgInfoIntrinsic>(I))
			return false;
	/* A header phi may be used after the loop only if the loop leaves
	 * from the header alone: the body no longer runs after the header on
	 * the first iteration, so a use reached from an exit in the body would
	 * not be dominated by the phi any more (it would be by the value the
	 * phi folds to when the header is left with one predecessor). */
	SmallVector<BasicBlock *, 4> Exiting;
	L->getExitingBlocks(Exiting);
	bool onlyHeaderExits = all_of(Exiting, [&](BasicBlock *E) { return E == H; });
	for (PHINode &P : H->phis())
		for (User *U : P.users()) {
			Instruction *I = dyn_cast<Instruction>(U);
			if (!I || (I->getParent() != H && L->contains(I->getParent())))
				return false;
			if (I->getParent() != H && !onlyHeaderExits)
				return false;
		}
	ICmpInst *Cmp = cast<ICmpInst>(BI->getCondition());
	ConstantInt *C = cast<ConstantInt>(Crit->getIncomingValueForBlock(Pre));
	ConstantInt *K = cast<ConstantInt>(Cmp->getOperand(Cmp->getOperand(0) == Crit ? 1 : 0));
	bool r = Cmp->getOperand(0) == Crit
		? ICmpInst::compare(C->getValue(), K->getValue(), Cmp->getPredicate())
		: ICmpInst::compare(K->getValue(), C->getValue(), Cmp->getPredicate());
	BasicBlock *Body = BI->getSuccessor(r ? 0 : 1);
	if (Body->getSinglePredecessor() != H || isa<PHINode>(Body->begin()))
		return false;
	/* Debug records in the loop that describe a header phi would no
	 * longer be dominated by it: mark those variables optimized out. */
	for (PHINode &P : H->phis()) {
		SmallVector<DbgVariableIntrinsic *, 2> DIs;
		SmallVector<DbgVariableRecord *, 2> DVRs;
		findDbgUsers(DIs, &P, &DVRs);
		for (DbgVariableIntrinsic *DI : DIs)
			if (DI->getParent() != H && L->contains(DI->getParent()))
				DI->setKillLocation();
		for (DbgVariableRecord *DVR : DVRs)
			if (DVR->getParent() != H && L->contains(DVR->getParent()))
				DVR->setKillLocation();
	}
	H->removePredecessor(Pre);
	for (unsigned int k = 0;k < PBI->getNumSuccessors();k++)
		if (PBI->getSuccessor(k) == H)
			PBI->setSuccessor(k, Body);
	return true;
}

static bool invertConstEntryLoops(Function &F)
{
	bool Changed = false, again = true;
	while (again) {
		again = false;
		DominatorTree DT(F);
		LoopInfo LI(DT);
		for (Loop *L : LI.getLoopsInPreorder())
			if (invertConstEntryLoop(L)) {
				again = Changed = true;
				break;
			}
	}
	return Changed;
}

static bool headerPhisOK(Loop *L)
{
	SmallVector<AtomicCmpXchgInst *, 4> CASs;
	for (BasicBlock *BB : L->blocks())
		for (Instruction &I : *BB)
			if (AtomicCmpXchgInst *C = dyn_cast<AtomicCmpXchgInst>(&I))
				CASs.push_back(C);
	for (PHINode &P : L->getHeader()->phis()) {
		bool ok = false;
		for (PhiRel K : {REL_LOAD, REL_CASCMP, REL_CASRES}) {
			if (K != REL_LOAD && CASs.empty())
				continue;
			Value *Ptr = NULL;
			int Ord = -1;
			SmallPtrSet<PHINode *, 8> Seen;
			if (phiRelated(&P, K, CASs, Ptr, Ord, Seen)) {
				ok = true;
				break;
			}
		}
		if (!ok)
			return false;
	}
	return true;
}

static bool calls(Instruction &I, StringRef Name)
{
	if (CallBase *CB = dyn_cast<CallBase>(&I))
		if (Function *F = CB->getCalledFunction())
			return F->getName() == Name;
	return false;
}

/* assume() blocks or does nothing: no effect on other threads */
static bool isAssumeCall(Instruction &I)
{
	return calls(I, "__VERIFIER_assume") || calls(I, "cds_assume");
}

/* Has the instruction no effect visible to other threads?  (Loads count
 * as harmless: they are what a spin iteration re-executes.) */
static bool harmless(Instruction &I)
{
	if (isa<LoadInst>(I) || isa<DbgInfoIntrinsic>(I) || isAssumeCall(I))
		return true;
	if (IntrinsicInst *II = dyn_cast<IntrinsicInst>(&I))
		switch (II->getIntrinsicID()) {
		case Intrinsic::lifetime_start:
		case Intrinsic::lifetime_end:
		case Intrinsic::assume:		/* optimizer facts, no code */
		case Intrinsic::experimental_noalias_scope_decl:
		case Intrinsic::expect:
			return true;
		default:
			break;
		}
	return !(isa<CallBase>(I) || I.mayHaveSideEffects() || I.mayWriteToMemory());
}

static bool isAtomicWrite(Instruction &I)
{
	return isa<AtomicCmpXchgInst>(I) || isa<AtomicRMWInst>(I) ||
		(isa<StoreInst>(I) && cast<StoreInst>(I).isAtomic());
}

/* Can an atomic write of L be followed, in the same iteration of L, by the
 * header of one of the loops in Inner (where cds_spin_start clears the
 * thread's "the iteration wrote" flags)?  An iteration of L ends at L's
 * header.  RMWs: count fetch-and-ops and exchanges too (spin loops); FAI
 * ZNE waits look only at the flag of other writes, and find the FAIs
 * in the thread's events. */
static bool writeReachesHeader(Loop *L, const SmallPtrSetImpl<BasicBlock *> &Inner,
		bool RMWs)
{
	auto isWrite = [RMWs](Instruction &I) {
		return isAtomicWrite(I) && (RMWs || !isa<AtomicRMWInst>(I));
	};
	SmallPtrSet<BasicBlock *, 16> Seen;
	SmallVector<BasicBlock *, 16> W;
	auto visit = [&](BasicBlock *S) {
		if (!L->contains(S) || S == L->getHeader())
			return false;
		if (Inner.count(S))
			return true;
		if (Seen.insert(S).second)
			W.push_back(S);
		return false;
	};
	for (BasicBlock *BB : L->blocks()) {
		if (!any_of(*BB, isWrite))
			continue;
		/* A CAS writes only when it succeeds: if its block's only
		 * writes are CASes and it branches on the success of one of
		 * them, only the success edge follows a write. */
		BranchInst *BI = dyn_cast<BranchInst>(BB->getTerminator());
		AtomicCmpXchgInst *C = BI && BI->isConditional()
			? extractsFromCAS(BI->getCondition(), 1) : NULL;
		bool onlyCAS = all_of(*BB, [&](Instruction &I) {
			return !isWrite(I) || isa<AtomicCmpXchgInst>(I);
		});
		if (C && C->getParent() == BB && onlyCAS &&
				count_if(*BB, [](Instruction &I) { return isa<AtomicCmpXchgInst>(I); }) == 1) {
			if (visit(BI->getSuccessor(0)))
				return true;
		} else if (Seen.insert(BB).second) {
			W.push_back(BB);
		}
	}
	while (!W.empty()) {
		BasicBlock *BB = W.pop_back_val();
		for (BasicBlock *S : successors(BB))
			if (visit(S))
				return true;
	}
	return false;
}

static bool isSpinLoop(Loop *L)
{
	bool hasLoad = false;
	for (BasicBlock *BB : L->blocks()) {
		for (Instruction &I : *BB) {
			if (isa<LoadInst>(I)) {
				hasLoad = true;
				continue;
			}
			if (isAssumeCall(I))
				continue;
			/* atomic writes are allowed: the runtime blocks only
			 * iterations in which none of them wrote (a failed CAS is
			 * a read) */
			if (isa<AtomicCmpXchgInst>(I) || isa<AtomicRMWInst>(I)) {
				hasLoad = true;
				continue;
			}
			if (StoreInst *SI = dyn_cast<StoreInst>(&I))
				if (SI->isAtomic())
					continue;
			if (!harmless(I))
				return false;
		}
	}
	if (!hasLoad)
		return false;
	return headerPhisOK(L);
}


/* GenMC's zero-net-effect loops (SpinAssumePass), checked on the blocks
 * that lead from the header to one latch. */
static void backPath(Loop *L, BasicBlock *Latch, SmallPtrSetImpl<BasicBlock *> &S)
{
	SmallVector<BasicBlock *, 8> W;
	S.insert(Latch);
	W.push_back(Latch);
	while (!W.empty()) {
		BasicBlock *BB = W.pop_back_val();
		if (BB == L->getHeader())
			continue;
		for (BasicBlock *P : predecessors(BB))
			if (L->contains(P) && S.insert(P).second)
				W.push_back(P);
	}
}

static bool cancelingRMWs(AtomicRMWInst *A, AtomicRMWInst *B)
{
	if (!samePtr(A->getPointerOperand(), B->getPointerOperand()))
		return false;
	ConstantInt *CA = dyn_cast<ConstantInt>(A->getValOperand());
	ConstantInt *CB = dyn_cast<ConstantInt>(B->getValOperand());
	if (!CA || !CB || CA->getBitWidth() != CB->getBitWidth())
		return false;
	AtomicRMWInst::BinOp OA = A->getOperation(), OB = B->getOperation();
	if ((OA == AtomicRMWInst::Add && OB == AtomicRMWInst::Sub) ||
			(OA == AtomicRMWInst::Sub && OB == AtomicRMWInst::Add))
		return CA->getValue() == CB->getValue();
	return OA == OB && (OA == AtomicRMWInst::Add || OA == AtomicRMWInst::Sub) &&
		(CA->getValue() + CB->getValue()).isZero();
}

/* FAI ZNE: the path does a fetch-and-add and then its inverse, and nothing
 * else with an effect except CASes before the inverse.  Returns where the
 * thread may wait, and the location.  Two shapes:
 *  - inc ... dec, no loop exit after dec: wait before dec (GenMC's);
 *  - dec ... inc ... exits, with dec first in the header (the loop
 *    rotated, the first inc peeled before it): wait before dec too; the
 *    runtime checks that the thread's last write was a FAI of the
 *    location. */
static Instruction *faiZNE(Loop *L, BasicBlock *Latch, DominatorTree &DT, Value *&Ptr)
{
	SmallPtrSet<BasicBlock *, 16> P;
	backPath(L, Latch, P);
	SmallVector<AtomicRMWInst *, 2> F;
	SmallVector<AtomicCmpXchgInst *, 4> C;
	for (BasicBlock *BB : P)
		for (Instruction &I : *BB) {
			if (AtomicRMWInst *R = dyn_cast<AtomicRMWInst>(&I))
				F.push_back(R);
			else if (AtomicCmpXchgInst *X = dyn_cast<AtomicCmpXchgInst>(&I))
				C.push_back(X);
			else if (!harmless(I))
				return NULL;
		}
	if (F.size() != 2)
		return NULL;
	AtomicRMWInst *A = F[0], *B = F[1];
	if (!DT.dominates(A, B))
		std::swap(A, B);
	if (!DT.dominates(A, B) || !DT.dominates(B->getParent(), Latch) || !cancelingRMWs(A, B))
		return NULL;
	Ptr = B->getPointerOperand();
	SmallVector<BasicBlock *, 4> Exiting;
	for (BasicBlock *BB : P)
		if (L->isLoopExiting(BB))
			Exiting.push_back(BB);
	/* inc ... dec: no exit at or after dec */
	bool exitAfterB = false;
	for (BasicBlock *E : Exiting)
		if (E == B->getParent() || DT.dominates(B->getParent(), E))
			exitAfterB = true;
	if (!exitAfterB) {
		for (AtomicCmpXchgInst *X : C)
			if (!DT.dominates(X, B))
				return NULL;
		return B;
	}
	/* rotated: dec first in the header, every exit after inc */
	if (!C.empty() || A->getParent() != L->getHeader())
		return NULL;
	for (BasicBlock *E : Exiting)
		if (!DT.dominates(B->getParent(), E))
			return NULL;
	for (Instruction &I : *L->getHeader()) {
		if (&I == A)
			break;
		if (isa<LoadInst>(I))
			return NULL;	/* the iteration would start with a load */
	}
	return A;
}

/* Lock ZNE: the path locks a mutex, reads, and unlocks it.  Returns the
 * unlock. */
static Instruction *lockZNE(Loop *L, BasicBlock *Latch, DominatorTree &DT,
		PostDominatorTree &PDT)
{
	SmallPtrSet<BasicBlock *, 16> P;
	backPath(L, Latch, P);
	SmallVector<CallBase *, 2> Lk, Un;
	for (BasicBlock *BB : P)
		for (Instruction &I : *BB) {
			if (calls(I, "pthread_mutex_lock"))
				Lk.push_back(cast<CallBase>(&I));
			else if (calls(I, "pthread_mutex_unlock"))
				Un.push_back(cast<CallBase>(&I));
			else if (isa<PHINode>(I) && BB == L->getHeader())
				return NULL;
			else if (!harmless(I))
				return NULL;
		}
	if (Lk.size() != 1 || Un.size() != 1)
		return NULL;
	if (!DT.dominates(Lk[0], Un[0]) || !PDT.dominates(Un[0]->getParent(), Lk[0]->getParent()))
		return NULL;
	if (!samePtr(Lk[0]->getArgOperand(0), Un[0]->getArgOperand(0)))
		return NULL;
	return Un[0];
}

/* Lock ZNE: may the thread block before the unlock U (holding the mutex,
 * as GenMC does) instead of on the backedge?  Only if every path from U
 * goes round the loop again, through a latch whose iteration is a lock ZNE
 * with the same unlock.  If a loop exit is reachable from U without
 * passing the header, the iteration that reaches U may be the one that
 * leaves the loop: blocking it there loses that behaviour (and, holding
 * the mutex, makes every thread that needs it look deadlocked). */
static bool lockZNEBlocksAtUnlock(Loop *L, Instruction *U,
		const SmallDenseMap<BasicBlock *, Instruction *, 4> &LockLatches)
{
	BasicBlock *H = L->getHeader();
	SmallPtrSet<BasicBlock *, 16> Seen;
	SmallVector<BasicBlock *, 8> W;
	W.push_back(U->getParent());
	Seen.insert(U->getParent());
	while (!W.empty()) {
		BasicBlock *BB = W.pop_back_val();
		for (BasicBlock *S : successors(BB)) {
			if (!L->contains(S))
				return false;		/* an exit after U */
			if (S == H) {
				auto It = LockLatches.find(BB);
				if (It == LockLatches.end() || It->second != U)
					return false;	/* a backedge that is no ZNE */
				continue;
			}
			if (Seen.insert(S).second)
				W.push_back(S);
		}
	}
	return true;
}

static std::string posOf(Instruction *I, Function &F, const char *what)
{
	if (DebugLoc DL = I->getDebugLoc())
		return (DL->getFilename() + ":" + Twine(DL.getLine())).str();
	return F.getName().str() + ": " + what;
}

/* GenMC's load annotation (SAVer), for the common shape: the loop's only
 * exit is its latch, which leaves the loop iff an atomic load of this
 * iteration compares in a given way with a constant.  A value that fails
 * the comparison takes the backedge and blocks (the loop has no atomic
 * writes), so the runtime lets the load read such a value only from the
 * write it would read by default.  Returns the load, or NULL. */
static LoadInst *spinExitLoad(Loop *L, DominatorTree &DT, CmpInst::Predicate &Pred,
		int64_t &C, unsigned &Bits)
{
	BasicBlock *Latch = L->getLoopLatch();
	if (!Latch || L->getExitingBlock() != Latch)
		return NULL;
	for (BasicBlock *BB : L->blocks())
		for (Instruction &I : *BB)
			if (isa<AtomicCmpXchgInst>(I) || isa<AtomicRMWInst>(I) || isa<StoreInst>(I))
				return NULL;
	BranchInst *BI = dyn_cast<BranchInst>(Latch->getTerminator());
	if (!BI || !BI->isConditional())
		return NULL;
	ICmpInst *Cmp = dyn_cast<ICmpInst>(BI->getCondition());
	if (!Cmp)
		return NULL;
	Value *A = Cmp->getOperand(0), *B = Cmp->getOperand(1);
	Pred = Cmp->getPredicate();
	if (isa<Constant>(A)) {
		std::swap(A, B);
		Pred = CmpInst::getSwappedPredicate(Pred);
	}
	LoadInst *LD = dyn_cast<LoadInst>(A);
	if (!LD || !LD->isAtomic() || !L->contains(LD) || !DT.dominates(LD, Latch->getTerminator()))
		return NULL;
	if (ConstantInt *CI = dyn_cast<ConstantInt>(B)) {
		if (CI->getBitWidth() > 64)
			return NULL;
		C = CI->getSExtValue();
		Bits = CI->getBitWidth();
	} else if (isa<ConstantPointerNull>(B)) {
		C = 0;
		Bits = 64;
	} else {
		return NULL;
	}
	/* the annotation is the exit condition */
	if (BI->getSuccessor(0) == L->getHeader())
		Pred = CmpInst::getInversePredicate(Pred);
	else if (BI->getSuccessor(1) != L->getHeader())
		return NULL;
	return LD;
}

static bool markSpinLoops(Function &F)
{
	if (!ClSpinAssume)
		return false;
	DominatorTree DT(F);
	PostDominatorTree PDT(F);
	LoopInfo LI(DT);
	SmallVector<Loop *, 8> Spins;
	/* ZNE latches: (loop, latch, instruction to block before (FAI, or
	 * the unlock of a lock ZNE) or NULL to block on the backedge (lock)) */
	struct ZNE { Loop *L; BasicBlock *Latch; Instruction *At; bool Fai; Value *Ptr; };
	SmallVector<ZNE, 8> Znes;
	SmallPtrSet<Loop *, 8> ZneLoops;
	/* Loops that call cds_spin_start (spin loops and FAI ZNE loops).  The
	 * runtime keeps a single "the iteration wrote" flag per thread, which
	 * cds_spin_start clears: an inner marked loop entered (or iterated)
	 * after a write of the enclosing iteration clears the flag, so that
	 * iteration would block although it wrote (or its FAI ZNE wait would
	 * miss its CAS).  So a loop is not marked if one of its atomic writes
	 * can reach the header of a marked inner loop before the iteration
	 * ends (for FAI ZNE, a write other than a fetch-and-op or exchange);
	 * an inner loop entered only before the writes is harmless.
	 * Children come after their parent in preorder, so visit it
	 * reversed. */
	SmallPtrSet<Loop *, 8> UsesFlag;
	SmallVector<Loop *, 8> Preorder = LI.getLoopsInPreorder();
	for (Loop *L : reverse(Preorder)) {
		SmallPtrSet<BasicBlock *, 8> InnerHeaders;
		for (Loop *C : UsesFlag)
			if (C != L && L->contains(C))
				InnerHeaders.insert(C->getHeader());
		bool inner = !InnerHeaders.empty() && writeReachesHeader(L, InnerHeaders, true);
		bool innerFai = !InnerHeaders.empty() && writeReachesHeader(L, InnerHeaders, false);
		bool spin = !inner && isSpinLoop(L);
		if (spin) {
			Spins.push_back(L);
			UsesFlag.insert(L);
		}
		if (!headerPhisOK(L))
			continue;
		SmallVector<BasicBlock *, 4> Latches;
		L->getLoopLatches(Latches);
		SmallDenseMap<BasicBlock *, Instruction *, 4> LockLatches;
		for (BasicBlock *Latch : Latches) {
			Value *Ptr = NULL;
			Instruction *D = innerFai ? NULL : faiZNE(L, Latch, DT, Ptr);
			if (D) {
				Znes.push_back({L, Latch, D, true, Ptr});
				ZneLoops.insert(L);
				UsesFlag.insert(L);
			} else if (!spin) {
				if (Instruction *U = lockZNE(L, Latch, DT, PDT))
					LockLatches[Latch] = U;
			}
		}
		SmallPtrSet<Instruction *, 4> Placed;
		for (BasicBlock *Latch : Latches) {
			auto It = LockLatches.find(Latch);
			if (It == LockLatches.end())
				continue;
			Instruction *U = It->second;
			if (!lockZNEBlocksAtUnlock(L, U, LockLatches)) {
				Znes.push_back({L, Latch, NULL, false, NULL});
			} else if (Placed.insert(U).second) {
				Znes.push_back({L, Latch, U, false, NULL});
			}
		}
	}
	if (Spins.empty() && Znes.empty())
		return false;
	Module *M = F.getParent();
	LLVMContext &Ctx = M->getContext();
	FunctionCallee Block = M->getOrInsertFunction("cds_spin_block", Type::getVoidTy(Ctx),
																								PointerType::getUnqual(Ctx));
	FunctionCallee Start = M->getOrInsertFunction("cds_spin_start", Type::getVoidTy(Ctx));
	FunctionCallee Annot = M->getOrInsertFunction("cds_spin_annot", Type::getVoidTy(Ctx),
			Type::getInt32Ty(Ctx), Type::getInt64Ty(Ctx), Type::getInt32Ty(Ctx));
	FunctionCallee ZFai = M->getOrInsertFunction("cds_zne_fai", Type::getVoidTy(Ctx),
			PointerType::getUnqual(Ctx), PointerType::getUnqual(Ctx));
	FunctionCallee ZLock = M->getOrInsertFunction("cds_zne_lock", Type::getVoidTy(Ctx),
																								PointerType::getUnqual(Ctx));
	/* ZNE calls first: they need the original latches */
	for (ZNE &Z : Znes) {
		if (Z.Fai) {
			IRBuilder<> IRB(Z.At);
			IRB.CreateCall(ZFai, {Z.Ptr, IRB.CreateGlobalString(posOf(Z.At, F, "fai zne loop"))});
		} else if (Z.At) {
			IRBuilder<> IRB(Z.At);
			IRB.CreateCall(ZLock, {IRB.CreateGlobalString(posOf(Z.At, F, "lock zne loop"))});
		} else {
			BasicBlock *NB = SplitEdge(Z.Latch, Z.L->getHeader(), &DT, &LI);
			IRBuilder<> IRB(NB->getTerminator());
			IRB.CreateCall(ZLock, {IRB.CreateGlobalString(posOf(&*Z.L->getHeader()->getFirstNonPHIIt(), F, "lock zne loop"))});
		}
	}
	for (Loop *L : ZneLoops)
		if (!is_contained(Spins, L)) {
			IRBuilder<> IRB(&*L->getHeader()->getFirstInsertionPt());
			IRB.CreateCall(Start, {});
		}
	for (Loop *L : Spins) {
		BasicBlock *Header = L->getHeader();
		CmpInst::Predicate Pred;
		int64_t C;
		unsigned Bits;
		if (LoadInst *LD = spinExitLoad(L, DT, Pred, C, Bits)) {
			IRBuilder<> IRB(LD);
			IRB.CreateCall(Annot, {IRB.getInt32(Pred), IRB.getInt64(C), IRB.getInt32(Bits)});
		}
		{
			IRBuilder<> IRB(&*Header->getFirstInsertionPt());
			IRB.CreateCall(Start, {});
		}
		SmallVector<BasicBlock *, 4> Latches;
		L->getLoopLatches(Latches);
		for (BasicBlock *Latch : Latches) {
			BasicBlock *NB = SplitEdge(Latch, Header, &DT, &LI);
			IRBuilder<> IRB(NB->getTerminator());
			IRB.CreateCall(Block, {IRB.CreateGlobalString(posOf(&*Header->getFirstNonPHIIt(), F, "spin loop"))});
		}
	}
	return true;
}

namespace {
/* Runs at the start of the pipeline.  The sanitize_thread attribute makes
 * LLVM's optimizations refuse to speculate loads and stores (e.g. hoisting a
 * plain load above the atomic flag check that guards it), which would create
 * data races that are not in the source.  ThreadSanitizer relies on the same
 * attribute.  No TSan instrumentation is added by it. */
struct CDSNoSpeculationPass : PassInfoMixin<CDSNoSpeculationPass> {
	PreservedAnalyses run(Module &M, ModuleAnalysisManager &) {
		for (Function &F : M)
			if (!F.isDeclaration() && !F.hasFnAttribute(Attribute::Naked))
				F.addFnAttr(Attribute::SanitizeThread);
		return PreservedAnalyses::all();
	}
	static bool isRequired() { return true; }
};

/* Check every function the pass changed: broken IR would otherwise be
 * caught only by clang's codegen, if at all (release clang does not run
 * the verifier), and miscompile or crash far from its cause. */
static cl::opt<bool> ClVerify("cds-verify", cl::init(true),
	cl::desc("Run the IR verifier on each function CDSPass changes"), cl::Hidden);

struct CDSModulePass : PassInfoMixin<CDSModulePass> {
	PreservedAnalyses run(Module &M, ModuleAnalysisManager &) {
		CDSPass P;
		P.doInitialization(M);
		bool Changed = false;
		for (Function &F : M) {
			/* A naked function has no prologue: its body is inline
			 * assembly, and calls added to it would run without a
			 * stack frame. */
			if (F.isDeclaration() || F.hasFnAttribute(Attribute::Naked))
				continue;
			bool FChanged = false;
			if (ClSpinAssume)
				FChanged |= invertConstEntryLoops(F);
			FChanged |= markSpinLoops(F);
			FChanged |= P.runOnFunction(F);
			if (FChanged && ClVerify && verifyFunction(F, &errs()))
				report_fatal_error(Twine("CDSPass produced invalid IR in function ") +
						F.getName());
			Changed |= FChanged;
		}
		return Changed ? PreservedAnalyses::none() : PreservedAnalyses::all();
	}
	static bool isRequired() { return true; }
};
}

/* Registered at OptimizerLast, which the new pass manager also runs at -O0.
 * Use: clang -fpass-plugin=/path/to/libCDSPass.so ...
 * or:  opt -load-pass-plugin=/path/to/libCDSPass.so -passes=cds ...
 */
extern "C" LLVM_ATTRIBUTE_WEAK ::llvm::PassPluginLibraryInfo
llvmGetPassPluginInfo() {
	return {LLVM_PLUGIN_API_VERSION, "CDSPass", LLVM_VERSION_STRING,
		[](PassBuilder &PB) {
			/* Spin loops are recognized in the shape GenMC sees them:
			 * GenMC never rotates loops, and a rotated loop peels its
			 * first exit check, letting a spinning thread fail it once
			 * more before blocking (more, equivalent executions).  Turn
			 * rotation off unless the user set it. */
			if (ClSpinAssume) {
				auto &Opts = cl::getRegisteredOptions();
				auto It = Opts.find("rotation-max-header-size");
				if (It != Opts.end() && It->second->getNumOccurrences() == 0)
					It->second->addOccurrence(0, "rotation-max-header-size", "0");
			}
			PB.registerPipelineStartEPCallback(
				[](ModulePassManager &MPM, OptimizationLevel) {
					MPM.addPass(CDSNoSpeculationPass());
				});
			PB.registerOptimizerLastEPCallback(
				[](ModulePassManager &MPM, OptimizationLevel, ThinOrFullLTOPhase) {
					MPM.addPass(CDSModulePass());
				});
			PB.registerPipelineParsingCallback(
				[](StringRef Name, ModulePassManager &MPM,
				   ArrayRef<PassBuilder::PipelineElement>) {
					if (Name == "cds") {
						MPM.addPass(CDSModulePass());
						return true;
					}
					return false;
				});
		}};
}
