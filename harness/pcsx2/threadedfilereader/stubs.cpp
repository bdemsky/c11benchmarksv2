// Stubs for host services used by ThreadedFileReader / FlatFileReader that are
// unrelated to the reader's threading: error-message plumbing, translation and
// thin stdio wrappers from common/FileSystem.cpp. No synchronization.
#include "common/Pcsx2Defs.h"
#include "common/Error.h"
#include "common/FileSystem.h"
#include "common/HostSys.h"
#include "common/Path.h"
#include "Host.h"

#include <cstdio>
#include <sys/stat.h>

void Error::SetString(Error* errptr, std::string description) {}
void Error::SetStringView(Error* errptr, std::string_view description) {}

std::FILE* FileSystem::OpenCFile(const char* filename, const char* mode, Error* error)
{
	return std::fopen(filename, mode);
}
int FileSystem::FSeek64(std::FILE* fp, s64 offset, int whence)
{
	return fseeko(fp, static_cast<off_t>(offset), whence);
}
s64 FileSystem::FSize64(std::FILE* fp)
{
	struct stat st;
	if (fstat(fileno(fp), &st) != 0)
		return -1;
	return static_cast<s64>(st.st_size);
}
size_t FileSystem::ReadFileWithProgress(std::FILE* fp, void* dst, size_t length, ProgressCallback* progress,
	Error* error, size_t chunk_size)
{
	return 0; // precaching is not exercised
}
std::string_view Path::GetFileName(const std::string_view path) { return path; }
u64 GetAvailablePhysicalMemory() { return 0; }
std::string_view Host::TranslateToStringView(const std::string_view context, const std::string_view msg) { return msg; }
