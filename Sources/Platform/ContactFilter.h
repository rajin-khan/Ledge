#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

// The macOS contact record stores the footprint after normalized position and velocity.
// Size is a driver estimate. A missing estimate leaves the motion and typing guards in charge.
static inline bool palmContact(const uint8_t *record) {
    float size;
    memcpy(&size, record + 48, sizeof size);
    return isfinite(size) && size > 2.0f;
}

// The driver serializes a device's frames. Only the first contact can start an edge gesture.
// A rejected stroke stays rejected until *all* fingers lift.
typedef enum { Idle, Tracking, Ignored } ContactPhase;
typedef struct {
    uint32_t generation;
    ContactPhase phase;
} ContactFilter;

static inline bool forwardFrame(ContactFilter *filter, uint32_t generation, float width, int count, float x,
                                float y) {
    if (filter->generation != generation) {
        filter->generation = generation;
        if (filter->phase != Idle)
            filter->phase = Ignored;
    }
    if (count == 0) {
        bool ending = filter->phase != Idle;
        filter->phase = Idle;
        return ending;
    }
    if (filter->phase == Ignored)
        return false;
    if (count > 1) {
        filter->phase = Ignored;
        return true;
    }
    if (filter->phase == Idle) {
        bool edge = fminf(fminf(x, 1 - x), fminf(y, 1 - y)) <= width;
        filter->phase = edge ? Tracking : Ignored;
        // Forward the first center contact as a cancellation to clear pending double taps.
    }
    return true;
}
