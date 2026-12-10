#pragma once
#include "core/libraries/libs.h"
// Resolves font.cpp's libkernel import table (what the HLE linker does at load time).
void HarnessBindFontImports(Libraries::HleModuleDefinition& module);
