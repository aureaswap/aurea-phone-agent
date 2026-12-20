#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "advp_cmdparse.h"

static int failures;
#define CHECK(cond, ...) do { if (!(cond)) { failures++; printf("FAIL line %d: ", __LINE__); printf(__VA_ARGS__); printf("\n"); } } while (0)

int main(void)
{
    advp_cmd_t cmd;

    /* Tap / swipe / key / type lines the app actually sends. */
    CHECK(advp_cmd_parse("click", &cmd) && strcmp(cmd.verb, "click") == 0
          && cmd.nargs == 0 && cmd.numbers_ok, "click");
    CHECK(advp_cmd_parse("move 135 -270 9", &cmd) && cmd.a == 135
          && cmd.b == -270 && cmd.c == 9 && cmd.nargs == 3, "move");
    CHECK(advp_cmd_parse("flick 0 -750 20", &cmd)
          && advp_stroke_in_range(cmd.a, cmd.b), "flick in range");
    CHECK(advp_cmd_parse("press_for 700", &cmd)
          && advp_press_for_in_range(cmd.a), "press_for 700 (long press)");
    CHECK(advp_cmd_parse("type hello world", &cmd)
          && strcmp(cmd.rest, "hello world") == 0, "type rest kept");
    CHECK(advp_cmd_parse("key cmd+space", &cmd)
          && strcmp(cmd.rest, "cmd+space") == 0, "key rest kept");
    CHECK(advp_cmd_parse("home down", &cmd)
          && strcmp(cmd.rest, "down") == 0, "home down");

    /* Malformed numbers must not become a silent no-op success. */
    CHECK(advp_cmd_parse("move abc 0 9", &cmd) && !cmd.numbers_ok,
          "move abc rejected");
    CHECK(advp_cmd_parse("move 10x 0 9", &cmd) && !cmd.numbers_ok,
          "move 10x rejected");
    CHECK(advp_cmd_parse("move 99999999999999999999 0 9", &cmd)
          && !cmd.numbers_ok, "move overflow rejected");
    CHECK(advp_cmd_parse("move 1 2 3 4", &cmd) && !cmd.numbers_ok,
          "move extra arg rejected");
    CHECK(advp_cmd_parse("move 10", &cmd) && cmd.nargs == 1,
          "move one arg counted");
    CHECK(!advp_cmd_parse("averylongverbname 1", &cmd),
          "overlong verb rejected");
    CHECK(!advp_cmd_parse("", &cmd), "empty line rejected");

    /* Ranges: stroke and press_for bounds are inclusive. */
    CHECK(advp_stroke_in_range(4000, -4000), "stroke bound ok");
    CHECK(!advp_stroke_in_range(4001, 0), "stroke over x");
    CHECK(!advp_stroke_in_range(0, -4001), "stroke over y");
    CHECK(advp_press_for_in_range(1) && advp_press_for_in_range(60000),
          "press_for bounds ok");
    CHECK(!advp_press_for_in_range(0) && !advp_press_for_in_range(60001),
          "press_for out of range");

    /* Keyboard: ASCII typable, Japanese/controls are not. */
    uint8_t usage;
    bool shift;
    CHECK(advp_ascii_key('a', &usage, &shift) && usage == 0x04 && !shift, "a");
    CHECK(advp_ascii_key('A', &usage, &shift) && usage == 0x04 && shift, "A");
    CHECK(advp_ascii_key(' ', &usage, &shift) && usage == 0x2C, "space");
    CHECK(advp_ascii_key('\n', &usage, &shift) && usage == 0x28, "newline=enter");
    CHECK(!advp_ascii_key('\0', &usage, &shift), "NUL not typable");
    const char *jp = "天気";
    CHECK(!advp_ascii_key(jp[0], &usage, &shift),
          "non-ASCII byte not typable");

    /* Key combos validate whole before anything is pressed. */
    CHECK(advp_key_token_known("cmd") && advp_key_token_known("space")
          && advp_key_token_known("enter") && advp_key_token_known("v"),
          "known tokens");
    CHECK(!advp_key_token_known("unknown") && !advp_key_token_known("")
          && !advp_key_token_known("cmd+space"),
          "unknown tokens rejected");

    /* Paced move: exact total, per-report delta fits int8. */
    CHECK(advp_move_steps(0, 0, 9) == 0, "zero move no steps");
    CHECK(advp_move_steps(90, 0, 9) == 10, "90 at speed 9");
    CHECK(advp_move_steps(4000, 4000, 40) > 0, "max stroke steps");
    long dx = 1234, dy = -987, n = advp_move_steps(dx, dy, 9);
    long sent_x = 0, sent_y = 0;
    for (long i = 1; i <= n; i++) {
        long x = dx * i / n - sent_x, y = dy * i / n - sent_y;
        CHECK(x >= -127 && x <= 127 && y >= -127 && y <= 127,
              "report delta in int8: %ld %ld", x, y);
        sent_x += x;
        sent_y += y;
    }
    CHECK(sent_x == dx && sent_y == dy, "move total exact");

    if (failures) {
        printf("cmdparse: %d failures\n", failures);
        return 1;
    }
    printf("cmdparse: all cases pass\n");
    return 0;
}
