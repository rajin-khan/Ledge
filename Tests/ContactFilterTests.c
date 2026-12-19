#include "ContactFilter.h"
#include <assert.h>
#include <stdio.h>

int main(void) {
    ContactFilter filter = {0};
    assert(!forwardFrame(&filter, 1, 0.12f, 0, 0, 0));
    assert(forwardFrame(&filter, 1, 0.12f, 1, 0.5f, 0.5f));
    for (int i = 0; i < 1000; i++) {
        assert(!forwardFrame(&filter, 1, 0.12f, 1, 0.99f, 0.5f));
    }
    assert(forwardFrame(&filter, 1, 0.12f, 0, 0, 0));
    assert(forwardFrame(&filter, 1, 0.12f, 1, 0.99f, 0.5f));
    assert(forwardFrame(&filter, 1, 0.12f, 1, 0.99f, 0.6f));
    assert(forwardFrame(&filter, 1, 0.12f, 2, 0, 0));
    assert(!forwardFrame(&filter, 1, 0.12f, 1, 0.99f, 0.5f));
    assert(forwardFrame(&filter, 1, 0.12f, 0, 0, 0));
    assert(forwardFrame(&filter, 1, 0.12f, 1, 0.99f, 0.5f));
    assert(!forwardFrame(&filter, 2, 0.12f, 1, 0.99f, 0.5f));
    assert(forwardFrame(&filter, 2, 0.12f, 0, 0, 0));
    assert(forwardFrame(&filter, 2, 0.12f, 1, 0.03f, 0.5f));
    uint8_t contact[96] = {0};
    const float fingers[] = {0, 0.7f, 1.6f, 2.0f, NAN, INFINITY, -1};
    for (unsigned i = 0; i < sizeof fingers / sizeof fingers[0]; i++) {
        memcpy(contact + 48, &fingers[i], sizeof(float));
        assert(!palmContact(contact));
    }
    float broad = 2.01f;
    memcpy(contact + 48, &broad, sizeof broad);
    assert(palmContact(contact));
    // A fingertip can spread into a palm. Shrinking the contact must not restart the gesture.
    assert(filter.phase == Tracking);
    assert(forwardFrame(&filter, 2, 0.12f, palmContact(contact) ? 2 : 1, 0.03f, 0.52f));
    assert(filter.phase == Ignored);
    assert(!forwardFrame(&filter, 2, 0.12f, 1, 0.03f, 0.56f));
    assert(forwardFrame(&filter, 2, 0.12f, 0, 0, 0));
    // Palm at touchdown, followed by a fresh finger.
    assert(forwardFrame(&filter, 2, 0.12f, palmContact(contact) ? 2 : 1, 0.98f, 0.98f));
    assert(filter.phase == Ignored);
    assert(!forwardFrame(&filter, 2, 0.12f, 1, 0.98f, 0.94f));
    assert(forwardFrame(&filter, 2, 0.12f, 0, 0, 0));
    assert(forwardFrame(&filter, 2, 0.12f, 1, 0.98f, 0.5f));
    assert(filter.phase == Tracking);
    puts("Contact filter passed. Checked palm rejection and skipped 1,000 center-origin motion frames.");
}
