#include "advp_cmdparse.h"

#include <errno.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>

bool advp_cmd_parse(const char *line, advp_cmd_t *out)
{
    const char *rest = strchr(line, ' ');
    size_t verb_len = rest ? (size_t)(rest - line) : strlen(line);
    if (verb_len == 0 || verb_len >= sizeof(out->verb)) return false;
    memcpy(out->verb, line, verb_len);
    out->verb[verb_len] = '\0';
    out->rest = rest ? rest + 1 : "";
    out->a = out->b = 0;
    out->c = ADVP_DEFAULT_SPEED;
    out->nargs = 0;
    out->numbers_ok = true;
    long *slots[3] = { &out->a, &out->b, &out->c };
    const char *p = out->rest;
    while (*p) {
        while (*p == ' ') p++;
        if (!*p) break;
        if (out->nargs >= 3) { out->numbers_ok = false; break; }
        errno = 0;
        char *end = NULL;
        long v = strtol(p, &end, 10);
        if (errno == ERANGE || end == p ||
            (*end && *end != ' ')) {
            out->numbers_ok = false;
            break;
        }
        *slots[out->nargs++] = v;
        p = end;
    }
    return true;
}

bool advp_stroke_in_range(long dx, long dy)
{
    return dx >= -ADVP_MAX_MOVE_UNITS && dx <= ADVP_MAX_MOVE_UNITS &&
           dy >= -ADVP_MAX_MOVE_UNITS && dy <= ADVP_MAX_MOVE_UNITS;
}

bool advp_press_for_in_range(long ms)
{
    return ms >= 1 && ms <= ADVP_PRESS_FOR_MAX_MS;
}

bool advp_ascii_key(char c, uint8_t *usage, bool *shift)
{
    /* Usages 0x1E to 0x38 in order; NUL where the key has no ASCII
     * character (Esc, the non-US key). */
    static const char plain[] = "1234567890\n\0\b\t -=[]\\\0;'`,./";
    static const char shifted[] = "!@#$%^&*()\0\0\0\0\0_+{}|\0:\"~<>?";
    *shift = false;
    if (c >= 'a' && c <= 'z') { *usage = (uint8_t)(0x04 + c - 'a'); return true; }
    if (c >= 'A' && c <= 'Z') { *usage = (uint8_t)(0x04 + c - 'A'); *shift = true; return true; }
    for (unsigned i = 0; c && i < sizeof(plain) - 1; i++) {
        if (plain[i] == c || shifted[i] == c) {
            *usage = (uint8_t)(0x1E + i);
            *shift = shifted[i] == c;
            return true;
        }
    }
    return false;
}

bool advp_key_token_known(const char *token)
{
    static const char *const named[] = {
        "enter", "esc", "backspace", "tab", "space",
        "right", "left", "down", "up",
        "ctrl", "shift", "alt", "cmd",
    };
    for (size_t i = 0; i < sizeof(named) / sizeof(named[0]); i++) {
        if (strcmp(token, named[i]) == 0) return true;
    }
    uint8_t usage;
    bool shift;
    return strlen(token) == 1 && advp_ascii_key(token[0], &usage, &shift);
}

long advp_move_steps(long dx, long dy, long speed)
{
    if (speed < 1) speed = 1;
    if (speed > ADVP_MAX_SPEED) speed = ADVP_MAX_SPEED;
    return (long)ceil(sqrt((double)dx * dx + (double)dy * dy) /
                      (double)speed);
}
