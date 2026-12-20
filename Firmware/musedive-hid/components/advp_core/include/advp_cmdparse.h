#pragma once

/* Pure parsing/validation for AdvLink commands (tap = click,
 * swipe = flick, key/type): no Bluetooth or timers, so it runs in
 * host tests. advp_cmd.c owns execution; this module only decides
 * whether a line is well-formed and in range, before any HID
 * report is sent. */

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* |DX|, |DY| of move and flick: 3.5 screen heights (about 1100
 * units each); keeps the paced-move dx * i in 32 bits. */
#define ADVP_MAX_MOVE_UNITS 4000
#define ADVP_PRESS_FOR_MAX_MS 60000
#define ADVP_DEFAULT_SPEED 10
#define ADVP_MAX_SPEED 40

typedef struct {
    char verb[12];
    const char *rest;   /* after the first space, or "" */
    long a, b, c;       /* numeric arguments; c defaults to speed */
    int nargs;          /* numeric arguments actually present */
    bool numbers_ok;    /* rest is only whole decimal numbers */
} advp_cmd_t;

/* Splits "<verb>[ rest]" and strictly parses up to 3 decimal
 * numbers from rest (overflow or trailing junk -> numbers_ok
 * false). False only when the verb does not fit. */
bool advp_cmd_parse(const char *line, advp_cmd_t *out);
bool advp_stroke_in_range(long dx, long dy);
bool advp_press_for_in_range(long ms);
/* US layout: the HID usage for an ASCII character, and whether it
 * needs Shift. False for anything the keyboard cannot type
 * (including every non-ASCII byte). */
bool advp_ascii_key(char c, uint8_t *usage, bool *shift);
/* A `key` token: a named key/modifier or one typable ASCII char.
 * Lets the caller validate a whole combo before pressing any of
 * it, so "cmd+unknown" presses nothing. */
bool advp_key_token_known(const char *token);
/* Paced-move report count for (dx, dy) at speed (clamped 1..40);
 * 0 for a zero move. Per-report deltas stay inside int8. */
long advp_move_steps(long dx, long dy, long speed);

#ifdef __cplusplus
}
#endif
