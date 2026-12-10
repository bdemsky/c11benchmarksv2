// Harness for pcsx2/CDVD/ThreadedFileReader.cpp, driven through the program's
// own FlatFileReader subclass the way InputIsoFile (pcsx2/CDVD/InputIsoFile.cpp)
// drives it: Open, SetDataOffset/SetBlockSize, ReadSync, BeginRead/FinishRead
// pairs, Close, destruction.
//
// Threads: constructing the reader in main starts its decompression thread
// (thread 1, created by ThreadedFileReader's constructor); main then spawns one
// client std::thread (thread 2) that issues the reads, as the emulator's CDVD
// code does from a single thread.
#include "CDVD/FlatFileReader.h"

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <thread>
#include <unistd.h>

#define CHECK(cond)                                                              \
	do                                                                           \
	{                                                                            \
		if (!(cond))                                                             \
		{                                                                        \
			std::fprintf(stderr, "CHECK failed: %s (%s:%d)\n", #cond, __FILE__, __LINE__); \
			std::abort();                                                        \
		}                                                                        \
	} while (0)

static constexpr u32 kSector = 2048;
static constexpr u32 kSectors = 320; // 640 KiB: five 128 KiB chunks of FlatFileReader
static char s_path[] = "/tmp/pcsx2_tfr_harnessXXXXXX";

static u8 Expected(u64 pos) { return static_cast<u8>((pos * 7) ^ (pos >> 11)); }

static void MakeImage()
{
	const int fd = mkstemp(s_path);
	CHECK(fd >= 0);
	std::unique_ptr<u8[]> data(new u8[kSectors * kSector]);
	for (u64 i = 0; i < u64(kSectors) * kSector; i++)
		data[i] = Expected(i);
	CHECK(write(fd, data.get(), kSectors * kSector) == static_cast<ssize_t>(kSectors * kSector));
	close(fd);
}

static void CheckSector(const u8* buf, u32 lsn)
{
	for (u32 i = 0; i < kSector; i++)
		CHECK(buf[i] == Expected(u64(lsn) * kSector + i));
}

static void Client(ThreadedFileReader* reader)
{
	// InputIsoFile::Open: InputIsoFile.cpp:197
	CHECK(reader->Open(s_path, nullptr));
	// InputIsoFile::tryIsoType: InputIsoFile.cpp:253-256
	reader->SetDataOffset(0);
	reader->SetBlockSize(kSector);
	CHECK(reader->GetBlockCount() == kSectors);

	alignas(16) u8 buf[kSector];

	// Synchronous read: InputIsoFile::ReadSync -> m_reader->ReadSync (line 67)
	std::memset(buf, 0, sizeof(buf));
	int ret = reader->ReadSync(buf, 16, 1);
	CHECK(ret > 0);
	CheckSector(buf, 16);

	// Asynchronous reads: InputIsoFile::BeginRead2 (line 88) followed by
	// InputIsoFile::FinishRead3 (line 103), which treats ret <= 0 as an error and
	// then consumes m_readbuffer. Sequential sectors, a seek forward across chunks,
	// a seek back and the last sector of the image.
	static constexpr u32 lsns[] = {17, 18, 19, 200, 201, 3, kSectors - 1};
	for (u32 lsn : lsns)
	{
		std::memset(buf, 0, sizeof(buf));
		reader->BeginRead(buf, lsn, 1);
		ret = reader->FinishRead();
		CHECK(ret > 0);
		CheckSector(buf, lsn);
	}

	// One more synchronous read after the async ones.
	std::memset(buf, 0, sizeof(buf));
	ret = reader->ReadSync(buf, 64, 1);
	CHECK(ret > 0);
	CheckSector(buf, 64);

	// InputIsoFile::Close: InputIsoFile.cpp:233
	reader->Close();
}

int main()
{
	MakeImage();
	{
		auto reader = std::make_unique<FlatFileReader>(); // thread 1: read thread
		std::thread client(Client, reader.get());           // thread 2: CDVD client
		client.join();
	} // ~ThreadedFileReader joins the read thread
	unlink(s_path);
	return 0;
}
