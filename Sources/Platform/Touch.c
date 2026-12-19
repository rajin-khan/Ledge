#include "Touch.h"
#include "ContactFilter.h"
#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <stdatomic.h>
#include <string.h>
#include <time.h>

// MultitouchSupport is private. Read only the leading fields of a single contact.
// Multiple fingers cancel edge tracking. macOS scroll events handle window gestures.
static ContactHandler deliver;
// Publish width and generation together so queued events from an old session can be ignored.
static _Atomic(uint64_t) configuration;
void configureContacts(float width, uint32_t generation) {
    uint32_t bits;
    memcpy(&bits, &width, sizeof bits);
    atomic_store(&configuration, ((uint64_t)generation << 32) | bits);
}
static CFArrayRef devices;
static const void *trackpad;
typedef void (*Frame)(const void *, const void *, size_t, double, size_t);

static void receive(const void *dev, const void *contacts, size_t count, double t, size_t frame) {
    static ContactFilter filter;
    uint64_t config = atomic_load(&configuration);
    uint32_t generation = config >> 32;
    uint32_t bits = (uint32_t)config;
    float width;
    memcpy(&width, &bits, sizeof width);
    if (width <= 0) {
        filter.phase = Idle;
        return;
    }
    int32_t id = 0, state = 0;
    float x = 0, y = 0;
    int touches = count > 1 ? 2 : (int)count;
    if (touches == 1 && contacts) {
        const uint8_t *bytes = contacts;
        memcpy(&id, bytes + 16, 4);
        memcpy(&state, bytes + 20, 4);
        memcpy(&x, bytes + 32, 4);
        memcpy(&y, bytes + 36, 4);
        if (state != 3 && state != 4)
            touches = 0;
        else if (!(x >= -0.05 && x <= 1.05 && y >= -0.05 && y <= 1.05) || palmContact(bytes))
            touches = 2; // Same cancellation path as a second finger, including mid-slide.
    } else if (!contacts)
        touches = 0;
    if (!forwardFrame(&filter, generation, width, touches, x, y))
        return;
    double now = (double)clock_gettime_nsec_np(CLOCK_UPTIME_RAW) / 1e9;
    deliver(touches, id, x, y, now, generation);
}

int attachTrackpad(ContactHandler handler) {
    static void *lib;
    if (!lib)
        lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",
                     RTLD_LAZY);
    if (!lib)
        return -1;
    CFArrayRef (*list)(void) = dlsym(lib, "MTDeviceCreateList");
    int (*size)(const void *, int *, int *) = dlsym(lib, "MTDeviceGetSensorSurfaceDimensions");
    void (*subscribe)(const void *, Frame) = dlsym(lib, "MTRegisterContactFrameCallback");
    int (*start)(const void *, int) = dlsym(lib, "MTDeviceStart");
    bool (*running)(const void *) = dlsym(lib, "MTDeviceIsRunning");
    if (!list || !size || !subscribe || !start || !running)
        return -1;
    if (trackpad)
        return running(trackpad) ? 0 : start(trackpad, 0);
    if (devices)
        CFRelease(devices);
    devices = list();
    if (!devices)
        return -2;
    for (long i = 0; i < CFArrayGetCount(devices); i++) {
        const void *dev = CFArrayGetValueAtIndex(devices, i);
        int w = 0, h = 0;
        size(dev, &w, &h);
        if (w < 7000 || h < 4500 || w < h)
            continue;
        deliver = handler;
        trackpad = dev;
        subscribe(dev, receive);
        return start(dev, 0);
    }
    return -2;
}

// Called on the main thread. A preview can run before gesture permissions are granted.
int playTrackpadPulse(int32_t waveform) {
    if (waveform != 3 && waveform != 4 && waveform != 6)
        return -1;
    static void *library;
    static int (*identifier)(const void *, uint64_t *);
    static CFTypeRef (*create)(uint64_t);
    static int (*openActuator)(CFTypeRef, int);
    static int (*actuate)(CFTypeRef, int32_t, int, int, int);
    static int (*closeActuator)(CFTypeRef);
    static bool (*builtIn)(const void *);
    static CFArrayRef (*list)(void);
    if (!library) {
        library = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",
                         RTLD_LAZY);
        if (!library)
            return -1;
        list = dlsym(library, "MTDeviceCreateList");
        builtIn = dlsym(library, "MTDeviceIsBuiltIn");
        identifier = dlsym(library, "MTDeviceGetDeviceID");
        create = dlsym(library, "MTActuatorCreateFromDeviceID");
        openActuator = dlsym(library, "MTActuatorOpen");
        actuate = dlsym(library, "MTActuatorActuate");
        closeActuator = dlsym(library, "MTActuatorClose");
    }
    if (!identifier || !create || !openActuator || !actuate || !closeActuator)
        return -2;
    uint64_t id = 0;
    if (trackpad) {
        if (identifier(trackpad, &id) != 0)
            return -3;
    } else if (list && builtIn) {
        CFArrayRef candidates = list();
        if (!candidates)
            return -3;
        for (CFIndex i = 0; i < CFArrayGetCount(candidates); i++) {
            const void *candidate = CFArrayGetValueAtIndex(candidates, i);
            if (builtIn(candidate) && identifier(candidate, &id) == 0 && id)
                break;
            id = 0;
        }
        CFRelease(candidates);
    }
    if (!id)
        return -3;
    // Some Force Touch controllers accept only one waveform per open handle.
    CFTypeRef motor = create(id);
    if (!motor)
        return -4;
    int error = openActuator(motor, 0);
    if (error == 0) {
        error = actuate(motor, waveform, 0, 0, 0);
        closeActuator(motor);
    }
    CFRelease(motor);
    return error;
}
