// Cydia Substrate's MSHookMessageEx for the simulator, where Substrate has no build: harness/pages builds Vesper there
// to photograph its pages. The method is put on the class itself (added when only a superclass has it), and the old
// implementation handed back, as Substrate does. Only copied into harness/pages' copy of the sources, never the phone's.
#import <TargetConditionals.h>
#if TARGET_OS_SIMULATOR
#import <objc/runtime.h>

void MSHookMessageEx(Class _class, SEL message, IMP hook, IMP *old) {
    Method method = class_getInstanceMethod(_class, message);
    if (!method) {
        if (old) *old = NULL;
        return;
    }
    IMP previous = method_getImplementation(method);
    if (!class_addMethod(_class, message, hook, method_getTypeEncoding(method))) previous = method_setImplementation(method, hook);
    if (old) *old = previous;
}
#endif
