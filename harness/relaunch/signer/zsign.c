// A stand-in for LiveContainer's Frameworks/ZSign.dylib: it needs @rpath/HarnessSSL.framework/HarnessSSL and searches
// only @executable_path/Frameworks, which (as in the app LiveContainer runs) is not the folder it sits in.
int HarnessSSLVersion(void);
int HarnessSignerProbe(void) { return HarnessSSLVersion() * 10 + 1; }
