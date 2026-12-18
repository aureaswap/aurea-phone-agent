/*
 * AUREA original pixel renderer (clean-room replacement, 2026-12-18).
 *
 * Copyright 2026 AUREA. Licensed under the Apache License, Version 2.0.
 *
 * This file was written from the API specification in muse_pixel.h only.
 * It does not contain, copy, or derive from the Muse Gadget SDK avatar
 * implementation (which is outside the Apache-2.0 grant and is therefore
 * not fetched or bundled by this fork). The drawing below is an original
 * AUREA design: a simple rounded-square orb with two eyes and a mouth,
 * animated per mode on the 64x64 grid the header defines.
 */

#include "muse_pixel.h"

#include <math.h>
#include <stddef.h>

/* ---- frame state (one copy per translation unit: still / live) ---- */

static uint32_t grid[MUSE_PX_H][MUSE_PX_W];
static uint32_t backdrop = 0x0A0F1Eu; /* dark navy */
static int out_size = 64;

/* ---- small helpers ---- */

static float clampf(float v, float lo, float hi)
{
    return v < lo ? lo : (v > hi ? hi : v);
}

static uint32_t mix(uint32_t a, uint32_t b, float f)
{
    f = clampf(f, 0.0f, 1.0f);
    int ar = (int)(a >> 16 & 0xFFu), ag = (int)(a >> 8 & 0xFFu), ab = (int)(a & 0xFFu);
    int br = (int)(b >> 16 & 0xFFu), bg = (int)(b >> 8 & 0xFFu), bb = (int)(b & 0xFFu);
    int r = ar + (int)((br - ar) * f);
    int g = ag + (int)((bg - ag) * f);
    int bl = ab + (int)((bb - ab) * f);
    return ((uint32_t)r << 16) | ((uint32_t)g << 8) | (uint32_t)bl;
}

static void px(int x, int y, uint32_t rgb)
{
    if (x >= 0 && x < MUSE_PX_W && y >= 0 && y < MUSE_PX_H)
        grid[y][x] = rgb;
}

static void rect(int x0, int y0, int x1, int y1, uint32_t rgb)
{
    for (int y = y0; y <= y1; y++)
        for (int x = x0; x <= x1; x++)
            px(x, y, rgb);
}

/* Filled disc in grid coordinates. */
static void disc(float cx, float cy, float r, uint32_t rgb)
{
    int x0 = (int)floorf(cx - r), x1 = (int)ceilf(cx + r);
    int y0 = (int)floorf(cy - r), y1 = (int)ceilf(cy + r);
    for (int y = y0; y <= y1; y++)
        for (int x = x0; x <= x1; x++) {
            float dx = (float)x + 0.5f - cx, dy = (float)y + 0.5f - cy;
            if (dx * dx + dy * dy <= r * r)
                px(x, y, rgb);
        }
}

/* Rounded rectangle outline thickness 2, filled with fill. */
static void rounded_box(int x0, int y0, int x1, int y1, int rad,
                        uint32_t fill, uint32_t edge)
{
    for (int y = y0; y <= y1; y++)
        for (int x = x0; x <= x1; x++) {
            int cx = x < x0 + rad ? x0 + rad : (x > x1 - rad ? x1 - rad : x);
            int cy = y < y0 + rad ? y0 + rad : (y > y1 - rad ? y1 - rad : y);
            int dx = x - cx, dy = y - cy;
            if (dx * dx + dy * dy > rad * rad)
                continue;
            int inner = (x > x0 + 1 && x < x1 - 1 && y > y0 + 1 && y < y1 - 1);
            px(x, y, inner ? fill : edge);
        }
}

/* ---- accents ---- */

uint32_t muse_pixel_accent(muse_mode_t mode)
{
    switch (mode) {
    case MUSE_MODE_BOOT:      return 0xC9A227u; /* gold */
    case MUSE_MODE_IDLE:      return 0x2ECC71u; /* green */
    case MUSE_MODE_LISTENING: return 0x38BDF8u; /* sky */
    case MUSE_MODE_THINKING:  return 0xA78BFAu; /* violet */
    case MUSE_MODE_SPEAKING:  return 0xF5C542u; /* amber */
    case MUSE_MODE_ERROR:     return 0xEF4444u; /* red */
    case MUSE_MODE_OFF:       return 0x6B7280u; /* grey */
    default:                  return 0x2ECC71u;
    }
}

uint32_t muse_pixel_working_accent(void)
{
    return 0xA78BFAu; /* violet, matching THINKING */
}

void muse_pixel_set_background(uint32_t rgb)
{
    backdrop = rgb & 0xFFFFFFu;
}

void muse_pixel_set_size(int px_size)
{
    out_size = px_size > 0 ? px_size : 64;
}

/* ---- render ---- */

void muse_pixel_render(const muse_pose_t *pose)
{
    muse_pose_t p = { MUSE_MODE_IDLE, 0.0f, 0.0f, 0.0f, 0.0f, 0.0f };
    if (pose)
        p = *pose;
    if ((int)p.mode < 0 || p.mode >= MUSE_MODE_COUNT)
        p.mode = MUSE_MODE_IDLE;
    p.level = clampf(p.level, 0.0f, 1.0f);
    p.happy = clampf(p.happy, 0.0f, 1.0f);

    uint32_t accent = (p.mode == MUSE_MODE_THINKING && p.working > 0.5f)
                          ? muse_pixel_working_accent()
                          : muse_pixel_accent(p.mode);
    int off = (p.mode == MUSE_MODE_OFF);
    float t = p.t;

    /* Backdrop with a faint radial glow toward the accent. */
    for (int y = 0; y < MUSE_PX_H; y++)
        for (int x = 0; x < MUSE_PX_W; x++) {
            float dx = (float)x - 31.5f, dy = (float)y - 31.5f;
            float d = sqrtf(dx * dx + dy * dy) / 45.0f;
            float glow = clampf(0.30f - d * 0.30f, 0.0f, 0.30f);
            grid[y][x] = mix(backdrop, accent, off ? glow * 0.25f : glow);
        }

    /* Gentle bob; happy adds a bounce. */
    float bob = sinf(t * 2.2f) * 1.2f;
    if (p.happy > 0.0f)
        bob -= fabsf(sinf(t * 9.0f)) * 3.0f * p.happy;
    int oy = (int)lroundf(bob);

    /* Antenna with a mode-coloured tip (pulses while listening/speaking). */
    uint32_t body = off ? 0x2A2F3Au : 0x16233Fu;
    uint32_t edge = off ? 0x4B5563u : accent;
    rect(31, 8 + oy, 32, 15 + oy, edge);
    float pulse = 0.65f + 0.35f * sinf(t * 6.0f);
    uint32_t tip = (p.mode == MUSE_MODE_LISTENING || p.mode == MUSE_MODE_SPEAKING)
                       ? mix(accent, 0xFFFFFFu, 0.35f * pulse)
                       : accent;
    disc(31.5f, 7.0f + (float)oy, 3.2f, off ? 0x4B5563u : tip);

    /* Head: rounded square. */
    rounded_box(13, 16 + oy, 50, 53 + oy, 9, body, edge);

    /* Eyes. Blink briefly every few seconds when idle/listening. */
    int blink = 0;
    if (p.mode == MUSE_MODE_IDLE || p.mode == MUSE_MODE_LISTENING) {
        float ph = fmodf(t, 3.7f);
        blink = (ph > 3.55f);
    }
    uint32_t eye = off ? 0x6B7280u : 0xF8FAFCu;
    int eye_y = 30 + oy;
    int look = 0;
    if (p.mode == MUSE_MODE_THINKING)
        look = (int)lroundf(sinf(t * 1.6f) * 2.0f);
    if (p.mode == MUSE_MODE_ERROR) {
        /* X eyes */
        for (int i = -3; i <= 3; i++) {
            px(23 + i, eye_y + i, accent); px(23 + i, eye_y - i, accent);
            px(40 + i, eye_y + i, accent); px(40 + i, eye_y - i, accent);
        }
    } else if (off || blink) {
        rect(20, eye_y, 26, eye_y + 1, eye);
        rect(37, eye_y, 43, eye_y + 1, eye);
    } else if (p.happy > 0.5f) {
        /* Happy arc eyes (^ ^) */
        for (int i = -3; i <= 3; i++) {
            int lift = 3 - (i < 0 ? -i : i);
            px(23 + i, eye_y - lift, eye); px(23 + i, eye_y - lift + 1, eye);
            px(40 + i, eye_y - lift, eye); px(40 + i, eye_y - lift + 1, eye);
        }
    } else {
        disc(23.5f + (float)look, (float)eye_y, 3.4f, eye);
        disc(40.5f + (float)look, (float)eye_y, 3.4f, eye);
        disc(24.5f + (float)look, (float)eye_y - 1.0f, 1.2f, body);
        disc(41.5f + (float)look, (float)eye_y - 1.0f, 1.2f, body);
    }

    /* Cheeks when happy. */
    if (p.happy > 0.1f && !off) {
        uint32_t cheek = mix(body, 0xF472B6u, 0.55f * p.happy);
        disc(18.5f, 39.0f + (float)oy, 2.6f, cheek);
        disc(45.5f, 39.0f + (float)oy, 2.6f, cheek);
    }

    /* Mouth per mode. */
    int my = 43 + oy;
    if (p.mode == MUSE_MODE_SPEAKING) {
        float open = 1.0f + p.level * 4.0f + fabsf(sinf(t * 11.0f)) * 1.5f;
        disc(31.5f, (float)my + 1.0f, open, accent);
        disc(31.5f, (float)my + 1.0f, open * 0.55f, body);
    } else if (p.mode == MUSE_MODE_LISTENING) {
        int w = 2 + (int)lroundf(p.level * 5.0f);
        rect(32 - w, my, 31 + w, my + 1, accent);
    } else if (p.mode == MUSE_MODE_THINKING) {
        rect(27, my + 1, 36, my + 2, accent); /* flat, pondering */
    } else if (p.mode == MUSE_MODE_ERROR) {
        for (int i = -5; i <= 5; i++)
            px(31 + i, my + 3 - (5 - (i < 0 ? -i : i)) / 2, accent); /* frown */
    } else if (off) {
        rect(28, my + 1, 35, my + 1, eye);
    } else {
        /* Smile (idle/boot), wider when happy. */
        int w = 6 + (int)lroundf(p.happy * 3.0f);
        for (int i = -w; i <= w; i++) {
            int drop = (w - (i < 0 ? -i : i)) / 3;
            px(31 + i, my + drop, accent);
            px(31 + i, my + drop + 1, accent);
        }
    }

    /* Mode ornaments. */
    if (p.mode == MUSE_MODE_THINKING && !off) {
        /* Three orbiting dots. */
        for (int i = 0; i < 3; i++) {
            float a = t * 2.4f + (float)i * 2.094f;
            float cx = 31.5f + cosf(a) * 27.0f;
            float cy = 33.0f + sinf(a) * 27.0f;
            disc(cx, cy, 2.0f, accent);
        }
    } else if (p.mode == MUSE_MODE_BOOT) {
        /* Boot progress bar from mode_t (full at ~2s). */
        float f = clampf(p.mode_t / 2.0f, 0.0f, 1.0f);
        rect(17, 58, 46, 59, 0x334155u);
        rect(17, 58, 17 + (int)lroundf(f * 29.0f), 59, accent);
    } else if (p.mode == MUSE_MODE_LISTENING || p.mode == MUSE_MODE_SPEAKING) {
        /* Level bars at the bottom. */
        for (int i = 0; i < 7; i++) {
            float ph = fabsf(sinf(t * 7.0f + (float)i * 0.9f));
            int h = 1 + (int)lroundf(ph * (1.0f + p.level * 5.0f));
            int x = 20 + i * 4;
            rect(x, 61 - h, x + 1, 61, accent);
        }
    }
}

/* ---- readback ---- */

static uint16_t to_rgb565(uint32_t rgb)
{
    uint32_t r = (rgb >> 16) & 0xFFu, g = (rgb >> 8) & 0xFFu, b = rgb & 0xFFu;
    return (uint16_t)(((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3));
}

uint16_t muse_pixel_cell_rgb565(int x, int y)
{
    if (x < 0 || x >= MUSE_PX_W || y < 0 || y >= MUSE_PX_H)
        return 0;
    return to_rgb565(grid[y][x]);
}

void muse_pixel_scale(uint16_t *dst, int stride_px, int x0, int x1, int y0, int y1)
{
    if (!dst || stride_px <= 0)
        return;
    int size = out_size > 0 ? out_size : 64;
    for (int y = y0; y <= y1; y++) {
        int gy = y * MUSE_PX_H / size;
        if (gy < 0) gy = 0;
        if (gy >= MUSE_PX_H) gy = MUSE_PX_H - 1;
        for (int x = x0; x <= x1; x++) {
            int gx = x * MUSE_PX_W / size;
            if (gx < 0) gx = 0;
            if (gx >= MUSE_PX_W) gx = MUSE_PX_W - 1;
            dst[(y - y0) * stride_px + (x - x0)] = to_rgb565(grid[gy][gx]);
        }
    }
}
