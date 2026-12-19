#pragma once
#include <stdint.h>

typedef void (*ContactHandler)(int32_t count, int32_t identifier, float x, float y, double time,
                               uint32_t generation);
int attachTrackpad(ContactHandler handler);
void configureContacts(float width, uint32_t generation);
int playTrackpadPulse(int32_t waveform);
