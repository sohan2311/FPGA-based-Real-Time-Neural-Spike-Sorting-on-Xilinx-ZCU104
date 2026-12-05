#define _GNU_SOURCE
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <math.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/select.h>
#include <sys/stat.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

#include "axi_regs.h"
#include "font8x16.h"

static uint16_t C_BG_DARK;
static uint16_t C_TOPBAR;
static uint16_t C_PANEL_BG;
static uint16_t C_CARD_BG;
static uint16_t C_CARD_SEL;
static uint16_t C_BORDER;
static uint16_t C_BORDER_HI;
static uint16_t C_TEXT_PRI;
static uint16_t C_TEXT_SEC;
static uint16_t C_TEXT_DIM;
static uint16_t C_BTN_IDLE;
static uint16_t C_BTN_HOVER;
static uint16_t C_BTN_ACTIVE;
static uint16_t C_BTN_GREEN;
static uint16_t C_BTN_AMBER;
static uint16_t C_BTN_RED;
static uint16_t C_CYAN;
static uint16_t C_PINK;
static uint16_t C_GREEN;
static uint16_t C_AMBER;
static uint16_t C_PURPLE;

static void init_palette(void)
{
    C_BG_DARK    = argb1555(1, 10,  16,  28);
    C_TOPBAR     = argb1555(1, 14,  23,  40);
    C_PANEL_BG   = argb1555(1, 16,  26,  44);
    C_CARD_BG    = argb1555(1, 22,  35,  58);
    C_CARD_SEL   = argb1555(1, 24,  58,  92);
    C_BORDER     = argb1555(1, 48,  76, 118);
    C_BORDER_HI  = argb1555(1, 56, 189, 248);
    C_TEXT_PRI   = argb1555(1, 240, 246, 255);
    C_TEXT_SEC   = argb1555(1, 165, 190, 220);
    C_TEXT_DIM   = argb1555(1, 110, 135, 168);
    C_BTN_IDLE   = argb1555(1, 28,  45,  74);
    C_BTN_HOVER  = argb1555(1, 42,  72, 116);
    C_BTN_ACTIVE = argb1555(1, 14, 116, 168);
    C_BTN_GREEN  = argb1555(1, 16, 120,  76);
    C_BTN_AMBER  = argb1555(1, 168, 100, 12);
    C_BTN_RED    = argb1555(1, 156, 36,  48);
    C_CYAN       = argb1555(1, 56, 215, 255);
    C_PINK       = argb1555(1, 244, 114, 182);
    C_GREEN      = argb1555(1, 52, 232, 148);
    C_AMBER      = argb1555(1, 250, 184, 48);
    C_PURPLE     = argb1555(1, 192, 132, 252);
}

typedef enum {
    TAB_LIVE     = 0,
    TAB_RESULTS  = 1,
    TAB_DATASETS = 2,
    TAB_BENCH    = 3
} ui_tab_t;

typedef struct {
    int x, y, w, h;
} rect_t;

#define MAX_DATASETS 64
#define MAX_SAVED    32
#define MAX_BENCH    32

typedef struct {
    int      ds_idx;
    char     name[64];
    uint32_t total_spikes;
    float    u1_pct, u2_pct, u3_pct;
    uint32_t avg_hz;
    float    ei_ratio;
    char     state_short[32];
    uint16_t state_col;
} bench_row_t;

typedef struct {
    char name[128];
    char path[1024];
    int  is_builtin;
    int  frames;
} dataset_entry_t;

typedef struct {
    uint32_t total_spikes;
    uint32_t u1_cnt, u2_cnt, u3_cnt;
    uint32_t ch_cnt[4];
    uint32_t u1_hz, u2_hz, u3_hz, avg_hz;
    float    latency_us;
    uint32_t rd_idx;
    uint32_t fb_status;
    int      ext_active;
    int      fb_active;
    int      underrun;
    int      eff_sens;
    int      dip_sw;
    float    u1_pct, u2_pct, u3_pct;
    float    ei_ratio;
    const char *brain_state;
    uint16_t state_color;
    const char *dominant_unit;
    const char *clinical_note;
} telemetry_t;

static volatile sig_atomic_t g_running = 1;

static volatile uint32_t *g_axi = NULL;
static volatile uint16_t *g_hw_fb = NULL;
static uint16_t g_shadow_fb[FB_WIDTH * FB_HEIGHT];

static int g_mem_fd = -1;
static int g_mice_fd = -1;
static int g_mouse_is_evdev = 0;
static char g_mouse_dev_path[512] = "none";
static int g_tty_saved = 0;
static struct termios g_orig_termios;

static char g_workdir[512] = ".";
static char g_datasets_dir[540];
static char g_results_dir[540];
static char g_active_dataset[128] = "Builtin FPGA Generator";
static int  g_active_frames = 4096;

static ui_tab_t g_tab = TAB_LIVE;
static int g_cur_x = 640;
static int g_cur_y = 360;
static int g_mouse_btn = 0;
static int g_prev_btn  = 0;
static int g_mouse_seen = 0;

static int g_soft_pause = 0;
static int g_soft_sens_en = 1;
static int g_soft_sens_sel = 1;
static int g_force_builtin = 0;
static uint32_t g_ext_len_loaded = 4000;

static dataset_entry_t g_datasets[MAX_DATASETS];
static int g_num_datasets = 0;
static int g_selected_ds_idx = 0;
static int g_ds_page = 0;

static bench_row_t g_bench[MAX_BENCH];
static int         g_num_bench = 0;
static int         g_bench_running = 0;
static int         g_bench_idx = 0;
static int64_t     g_bench_t0_ms = 0;

static char g_saved_files[MAX_SAVED][128];
static int  g_num_saved = 0;
static char g_toast[160] = "USB Mouse ready: click tabs/controls or select a dataset.";
static time_t g_toast_ts = 0;
static time_t g_last_auto_save = 0;

static int64_t monotonic_ms(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (int64_t)ts.tv_sec * 1000LL + (int64_t)(ts.tv_nsec / 1000000L);
}

static void handle_sig(int sig)
{
    (void)sig;
    g_running = 0;
}

static void setup_stdin_nonblock(void)
{
    if (isatty(STDIN_FILENO)) {
        if (tcgetattr(STDIN_FILENO, &g_orig_termios) == 0) {
            struct termios raw = g_orig_termios;
            raw.c_lflag &= ~(ICANON | ECHO);
            raw.c_cc[VMIN]  = 0;
            raw.c_cc[VTIME] = 0;
            tcsetattr(STDIN_FILENO, TCSANOW, &raw);
            g_tty_saved = 1;
        }
    }
    int flags = fcntl(STDIN_FILENO, F_GETFL, 0);
    if (flags >= 0) fcntl(STDIN_FILENO, F_SETFL, flags | O_NONBLOCK);
}

static void restore_stdin(void)
{
    if (g_tty_saved) {
        tcsetattr(STDIN_FILENO, TCSANOW, &g_orig_termios);
        g_tty_saved = 0;
    }
}

static void set_toast(const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(g_toast, sizeof(g_toast), fmt, ap);
    va_end(ap);
    g_toast_ts = time(NULL);
}

static inline uint32_t reg_rd(uint32_t off)
{
    return g_axi[off >> 2];
}

static inline void reg_wr(uint32_t off, uint32_t val)
{
    g_axi[off >> 2] = val;
}

static uint32_t build_fb_ctrl_val(int fb_en, int cur_en, int soft_rst)
{
    uint32_t v = 0;
    if (fb_en)           v |= FB_CTRL_ENABLE;
    if (cur_en)          v |= FB_CTRL_CURSOR_EN;
    if (g_soft_pause)    v |= FB_CTRL_SOFT_PAUSE;
    if (soft_rst)        v |= FB_CTRL_SOFT_RESET;
    if (g_soft_sens_en)  v |= FB_CTRL_SENS_EN;
    v |= ((uint32_t)(g_soft_sens_sel & 3) << FB_CTRL_SENS_SHIFT);
    if (g_force_builtin) v |= FB_CTRL_BUILTIN;
    return v;
}

static void push_fb_ctrl(int fb_en, int cur_en, int soft_rst)
{
    reg_wr(REG_FB_CTRL, build_fb_ctrl_val(fb_en, cur_en, soft_rst));
}

static void pulse_hardware_reset(void)
{
    push_fb_ctrl(1, 1, 1);
    usleep(5000);
    push_fb_ctrl(1, 1, 0);

    uint32_t ctrl = reg_rd(REG_CTRL);
    reg_wr(REG_CTRL, ctrl | CTRL_RST_PTR);
    set_toast("Hardware pipeline counters & BRAM read pointer reset.");
}

static inline void fb_clear_transparent(void)
{
    memset(g_shadow_fb, 0, sizeof(g_shadow_fb));
}

static inline void fb_fill_opaque(uint16_t color)
{
    for (int i = 0; i < FB_WIDTH * FB_HEIGHT; ++i)
        g_shadow_fb[i] = color;
}

static void draw_rect(int x, int y, int w, int h, uint16_t color)
{
    if (w <= 0 || h <= 0) return;
    int x0 = (x < 0) ? 0 : x;
    int y0 = (y < 0) ? 0 : y;
    int x1 = (x + w > FB_WIDTH)  ? FB_WIDTH  : (x + w);
    int y1 = (y + h > FB_HEIGHT) ? FB_HEIGHT : (y + h);
    for (int yy = y0; yy < y1; ++yy) {
        uint16_t *row = &g_shadow_fb[yy * FB_STRIDE_PX + x0];
        for (int xx = 0; xx < (x1 - x0); ++xx)
            row[xx] = color;
    }
}

static void draw_rect_outline(int x, int y, int w, int h, int t, uint16_t color)
{
    draw_rect(x, y, w, t, color);
    draw_rect(x, y + h - t, w, t, color);
    draw_rect(x, y, t, h, color);
    draw_rect(x + w - t, y, t, h, color);
}

static void draw_panel(int x, int y, int w, int h, uint16_t bg, uint16_t border)
{
    draw_rect(x, y, w, h, bg);
    draw_rect_outline(x, y, w, h, 1, border);
}

static int pt_in_rect(int px, int py, rect_t r)
{
    return (px >= r.x && px < (r.x + r.w) && py >= r.y && py < (r.y + r.h));
}

static void draw_char_scale(int x, int y, char ch, uint16_t fg, uint16_t bg, int use_bg, int scale)
{
    unsigned char uc = (unsigned char)ch;
    if (uc < 32 || uc > 126) uc = '?';
    const uint8_t *glyph = FONT8X16[uc - 32];

    for (int row = 0; row < 16; ++row) {
        uint8_t bits = glyph[row];
        for (int col = 0; col < 8; ++col) {
            int on = (bits >> (7 - col)) & 1;
            if (!on && !use_bg) continue;
            uint16_t c = on ? fg : bg;
            for (int sy = 0; sy < scale; ++sy) {
                int py = y + row * scale + sy;
                if (py < 0 || py >= FB_HEIGHT) continue;
                for (int sx = 0; sx < scale; ++sx) {
                    int px = x + col * scale + sx;
                    if (px < 0 || px >= FB_WIDTH) continue;
                    g_shadow_fb[py * FB_STRIDE_PX + px] = c;
                }
            }
        }
    }
}

static void draw_text_s(int x, int y, uint16_t fg, uint16_t bg, int use_bg, int scale, const char *fmt, ...)
{
    char buf[256];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf, sizeof(buf), fmt, ap);
    va_end(ap);

    int adv = 8 * scale;
    for (int i = 0; buf[i] != '\0'; ++i) {
        draw_char_scale(x + i * adv, y, buf[i], fg, bg, use_bg, scale);
    }
}

static void draw_text(int x, int y, uint16_t fg, const char *fmt, ...)
{
    char buf[256];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf, sizeof(buf), fmt, ap);
    va_end(ap);

    for (int i = 0; buf[i] != '\0'; ++i)
        draw_char_scale(x + i * 8, y, buf[i], fg, 0, 0, 1);
}

static void draw_text_clip(int x, int y, int max_chars, uint16_t fg, const char *s)
{
    for (int i = 0; s[i] != '\0' && i < max_chars; ++i)
        draw_char_scale(x + i * 8, y, s[i], fg, 0, 0, 1);
}

static void draw_button(rect_t r, const char *label, int active, uint16_t active_col, uint16_t text_col)
{
    int hover = pt_in_rect(g_cur_x, g_cur_y, r);
    uint16_t bg = active ? active_col : (hover ? C_BTN_HOVER : C_BTN_IDLE);
    uint16_t bd = hover ? C_BORDER_HI : (active ? C_TEXT_PRI : C_BORDER);
    draw_panel(r.x, r.y, r.w, r.h, bg, bd);

    int len = (int)strlen(label);
    int tx = r.x + (r.w - len * 8) / 2;
    int ty = r.y + (r.h - 16) / 2;
    if (tx < r.x + 2) tx = r.x + 2;
    draw_text_clip(tx, ty, (r.w - 4) / 8, text_col, label);
}

static void draw_progress_bar(int x, int y, int w, int h, float frac, uint16_t fg, uint16_t bg)
{
    if (frac < 0.0f) frac = 0.0f;
    if (frac > 1.0f) frac = 1.0f;
    draw_panel(x, y, w, h, bg, C_BORDER);
    int fw = (int)((float)(w - 2) * frac);
    if (fw > 0) draw_rect(x + 1, y + 1, fw, h - 2, fg);
}

static int ends_with_ci(const char *s, const char *ext)
{
    size_t ls = strlen(s), le = strlen(ext);
    if (ls < le) return 0;
    return strcasecmp(s + ls - le, ext) == 0;
}

static int cmp_ds(const void *a, const void *b)
{
    const dataset_entry_t *da = (const dataset_entry_t *)a;
    const dataset_entry_t *db = (const dataset_entry_t *)b;
    if (da->is_builtin != db->is_builtin) return db->is_builtin - da->is_builtin;
    return strcasecmp(da->name, db->name);
}

static void scan_datasets(void)
{
    g_num_datasets = 0;

    snprintf(g_datasets[0].name, sizeof(g_datasets[0].name), "[BUILTIN] FPGA Synthetic Spike Gen");
    g_datasets[0].path[0] = '\0';
    g_datasets[0].is_builtin = 1;
    g_datasets[0].frames = 4096;
    g_num_datasets = 1;

    DIR *d = opendir(g_datasets_dir);
    if (!d) return;
    struct dirent *ent;
    while ((ent = readdir(d)) != NULL && g_num_datasets < MAX_DATASETS) {
        if (ent->d_name[0] == '.') continue;
        if (!ends_with_ci(ent->d_name, ".csv") && !ends_with_ci(ent->d_name, ".txt")) continue;

        dataset_entry_t *e = &g_datasets[g_num_datasets];
        snprintf(e->name, sizeof(e->name), "%s", ent->d_name);
        snprintf(e->path, sizeof(e->path), "%s/%s", g_datasets_dir, ent->d_name);
        e->is_builtin = 0;
        e->frames = 0;

        FILE *fp = fopen(e->path, "r");
        if (fp) {
            char line[256];
            int cnt = 0;
            while (fgets(line, sizeof(line), fp) && cnt < 4500) {
                char *p = line;
                while (*p == ' ' || *p == '\t') p++;
                if (*p == '\0' || *p == '\n' || *p == '#') continue;
                if (isalpha((unsigned char)*p)) continue;
                cnt++;
            }
            fclose(fp);
            e->frames = (cnt > (int)BRAM_MAX_FRAMES) ? (int)BRAM_MAX_FRAMES : cnt;
        }
        g_num_datasets++;
    }
    closedir(d);

    if (g_num_datasets > 2)
        qsort(&g_datasets[1], (size_t)(g_num_datasets - 1), sizeof(dataset_entry_t), cmp_ds);
}

static void scan_saved_results(void)
{
    g_num_saved = 0;
    DIR *d = opendir(g_results_dir);
    if (!d) return;
    struct dirent *ent;
    while ((ent = readdir(d)) != NULL && g_num_saved < MAX_SAVED) {
        if (ent->d_name[0] == '.') continue;
        if (ends_with_ci(ent->d_name, ".csv") || ends_with_ci(ent->d_name, ".txt")) {
            snprintf(g_saved_files[g_num_saved], 128, "%s", ent->d_name);
            g_num_saved++;
        }
    }
    closedir(d);
}

static int load_csv_into_bram(const char *filepath, const char *display_name)
{
    FILE *fp = fopen(filepath, "r");
    if (!fp) {
        set_toast("ERROR opening dataset: %s", filepath);
        return -1;
    }

    int16_t ch_buf[BRAM_MAX_FRAMES][4];
    int n_frames = 0;
    char line[512];

    while (fgets(line, sizeof(line), fp) && n_frames < (int)BRAM_MAX_FRAMES) {
        char *p = line;
        while (*p == ' ' || *p == '\t') p++;
        if (*p == '\0' || *p == '\r' || *p == '\n' || *p == '#') continue;
        if (isalpha((unsigned char)*p)) continue;

        for (char *q = p; *q; ++q) {
            if (*q == ',' || *q == ';') *q = ' ';
        }
        long v[4] = {0, 0, 0, 0};
        char *endp = p;
        int parsed = 0;
        for (int c = 0; c < 4; ++c) {
            while (*endp == ' ' || *endp == '\t') endp++;
            if (*endp == '\0' || *endp == '\r' || *endp == '\n') break;
            char *nextp = NULL;
            v[c] = strtol(endp, &nextp, 10);
            if (nextp == endp) break;
            endp = nextp;
            parsed++;
        }
        if (parsed >= 1) {
            for (int c = 0; c < 4; ++c) {
                long s = (c < parsed) ? v[c] : v[0];
                if (s >  32767L) s =  32767L;
                if (s < -32768L) s = -32768L;
                ch_buf[n_frames][c] = (int16_t)s;
            }
            n_frames++;
        }
    }
    fclose(fp);

    if (n_frames <= 0) {
        set_toast("Dataset has 0 valid numeric rows: %s", display_name);
        return -1;
    }

    reg_wr(REG_CTRL, 0);
    for (int i = 0; i < n_frames; ++i) {
        uint32_t word_a = ((uint32_t)(uint16_t)ch_buf[i][1] << 16) |
                          ((uint32_t)(uint16_t)ch_buf[i][0]);
        uint32_t word_b = ((uint32_t)(uint16_t)ch_buf[i][3] << 16) |
                          ((uint32_t)(uint16_t)ch_buf[i][2]);
        reg_wr(BRAM_BANK_A_OFF + (uint32_t)i * 4U, word_a);
        reg_wr(BRAM_BANK_B_OFF + (uint32_t)i * 4U, word_b);
    }

    g_ext_len_loaded = (uint32_t)n_frames;
    reg_wr(REG_EXT_LEN, g_ext_len_loaded);
    reg_wr(REG_RATE_DIV, 4950U);

    g_force_builtin = 0;
    g_soft_pause = 0;
    reg_wr(REG_CTRL, CTRL_EXT_EN | CTRL_EXT_LOOP | CTRL_RST_PTR);
    pulse_hardware_reset();

    snprintf(g_active_dataset, sizeof(g_active_dataset), "%s", display_name);
    g_active_frames = n_frames;
    set_toast("Loaded %d frames -> BRAM & started 30kSps sort: %s", n_frames, display_name);
    return 0;
}

static void activate_dataset_entry(int idx)
{
    if (idx < 0 || idx >= g_num_datasets) return;
    g_selected_ds_idx = idx;
    if (g_datasets[idx].is_builtin) {
        g_force_builtin = 1;
        g_soft_pause = 0;
        reg_wr(REG_CTRL, 0);
        pulse_hardware_reset();
        snprintf(g_active_dataset, sizeof(g_active_dataset), "Builtin FPGA Generator");
        g_active_frames = 4096;
        set_toast("Switched to BUILT-IN FPGA Synthetic Spike Generator.");
    } else {
        load_csv_into_bram(g_datasets[idx].path, g_datasets[idx].name);
    }
}

static void read_telemetry(telemetry_t *t)
{
    t->total_spikes = reg_rd(REG_TOTAL_SPIKES);
    t->u1_cnt       = reg_rd(REG_COUNT_U1);
    t->u2_cnt       = reg_rd(REG_COUNT_U2);
    t->u3_cnt       = reg_rd(REG_COUNT_U3);
    t->ch_cnt[0]    = reg_rd(REG_CH0_SPIKES);
    t->ch_cnt[1]    = reg_rd(REG_CH1_SPIKES);
    t->ch_cnt[2]    = reg_rd(REG_CH2_SPIKES);
    t->ch_cnt[3]    = reg_rd(REG_CH3_SPIKES);

    uint32_t rates  = reg_rd(REG_RATES_PACKED);
    t->u1_hz        = (rates)       & 0xFFU;
    t->u2_hz        = (rates >> 8)  & 0xFFU;
    t->u3_hz        = (rates >> 16) & 0xFFU;
    t->avg_hz       = (t->u1_hz + t->u2_hz + t->u3_hz) / 3U;

    uint32_t lat    = reg_rd(REG_LATENCY_CYC) & 0xFFFFU;
    t->latency_us   = (float)lat / CLK_PROC_MHZ;

    uint32_t st     = reg_rd(REG_STATUS);
    t->rd_idx       = st & 0x1FFFU;

    uint32_t fbs    = reg_rd(REG_FB_STATUS);
    t->fb_status    = fbs;
    t->fb_active    = (fbs & FB_STAT_ACTIVE)     ? 1 : 0;
    t->underrun     = (fbs & FB_STAT_UNDERRUN)   ? 1 : 0;
    t->ext_active   = (fbs & FB_STAT_EXT_ACTIVE) ? 1 : 0;
    t->eff_sens     = (int)FB_STAT_EFF_SENS(fbs);
    t->dip_sw       = (int)FB_STAT_DIP_SW(fbs);

    uint32_t sum_u = t->u1_cnt + t->u2_cnt + t->u3_cnt;
    if (sum_u > 0) {
        t->u1_pct = 100.0f * (float)t->u1_cnt / (float)sum_u;
        t->u2_pct = 100.0f * (float)t->u2_cnt / (float)sum_u;
        t->u3_pct = 100.0f * (float)t->u3_cnt / (float)sum_u;
    } else {
        t->u1_pct = t->u2_pct = t->u3_pct = 0.0f;
    }

    float inhib = (float)t->u1_cnt;
    float excit = (float)(t->u2_cnt + t->u3_cnt);
    t->ei_ratio = (inhib > 0.5f) ? (excit / inhib) : (excit > 0.0f ? 9.99f : 0.0f);

    if (t->u1_cnt >= t->u2_cnt && t->u1_cnt >= t->u3_cnt) {
        t->dominant_unit = "U1 FS-GABA Interneuron (Fast Spiking)";
    } else if (t->u2_cnt >= t->u1_cnt && t->u2_cnt >= t->u3_cnt) {
        t->dominant_unit = "U2 RS-Glutamate Pyramidal (Regular)";
    } else {
        t->dominant_unit = "U3 IB-Cortical Burster (Intrinsic Burst)";
    }

    if (t->avg_hz < 5) {
        t->brain_state   = "QUIET / SUBTHRESHOLD CORTEX (< 5 Hz)";
        t->state_color   = C_TEXT_SEC;
        t->clinical_note = "Low spontaneous extracellular action potential activity; resting state.";
    } else if (t->avg_hz < 25) {
        t->brain_state   = "BASELINE CORTICAL TONE (5 - 25 Hz)";
        t->state_color   = C_GREEN;
        t->clinical_note = "Balanced asynchronous firing typical of quiet wakefulness / baseline.";
    } else if (t->avg_hz < 55) {
        t->brain_state   = "ACTIVE SENSORIMOTOR RECRUITMENT (25-55 Hz)";
        t->state_color   = C_CYAN;
        t->clinical_note = "Task-engaged cortical assembly with clear U1/U2/U3 multi-unit clusters.";
    } else if (t->avg_hz < 100) {
        t->brain_state   = "HIGH GAMMA / BURST MODULATION (55-100 Hz)";
        t->state_color   = C_AMBER;
        t->clinical_note = "Elevated phasic burst firing and strong NEO nonlinear energy peaks.";
    } else {
        t->brain_state   = "SYNCHRONOUS HYPER-EXCITABLE (> 100 Hz)";
        t->state_color   = C_PINK;
        t->clinical_note = "Dense epileptiform-like multi-channel spike synchronization detected.";
    }
}

static void sanitize_stem(const char *in, char *out, size_t max_len)
{
    size_t j = 0;
    for (size_t i = 0; in[i] != '\0' && j + 1 < max_len; ++i) {
        char c = in[i];
        if (c == '.') break;
        if (isalnum((unsigned char)c) || c == '_' || c == '-')
            out[j++] = c;
        else
            out[j++] = '_';
    }
    if (j == 0) { snprintf(out, max_len, "session"); return; }
    out[j] = '\0';
}

static void write_results_pair(const telemetry_t *t, const char *csv_path, const char *txt_path, const char *iso_ts)
{
    static const int sens_lut[4] = {4, 8, 16, 24};
    int sens_x = sens_lut[t->eff_sens & 3];

    FILE *fcsv = fopen(csv_path, "w");
    if (fcsv) {
        fprintf(fcsv, "timestamp,dataset,source_mode,frames,sensitivity,state,total_spikes,u1_fs_gaba,u2_rs_pyramidal,u3_ib_burster,u1_hz,u2_hz,u3_hz,avg_hz,ch0_spikes,ch1_spikes,ch2_spikes,ch3_spikes,ei_ratio,latency_us,dominant_unit,cortical_state\n");
        fprintf(fcsv, "\"%s\",\"%s\",\"%s\",%d,%dx,\"%s\",%u,%u,%u,%u,%u,%u,%u,%u,%u,%u,%u,%u,%.2f,%.1f,\"%s\",\"%s\"\n",
                iso_ts, g_active_dataset, t->ext_active ? "EXTERNAL_BRAM" : "BUILTIN_GEN",
                g_active_frames, sens_x, g_soft_pause ? "PAUSED" : "RUNNING",
                t->total_spikes, t->u1_cnt, t->u2_cnt, t->u3_cnt,
                t->u1_hz, t->u2_hz, t->u3_hz, t->avg_hz,
                t->ch_cnt[0], t->ch_cnt[1], t->ch_cnt[2], t->ch_cnt[3],
                t->ei_ratio, t->latency_us, t->dominant_unit, t->brain_state);
        fclose(fcsv);
    }

    FILE *ftxt = fopen(txt_path, "w");
    if (ftxt) {
        fprintf(ftxt, "====================================================================\n");
        fprintf(ftxt, " NEURAL SPIKE LITE-OS — FPGA HARDWARE SPIKE SORTING RESULT REPORT\n");
        fprintf(ftxt, "====================================================================\n");
        fprintf(ftxt, " Timestamp         : %s\n", iso_ts);
        fprintf(ftxt, " Active Dataset    : %s (%d frames @ 30.000 kSps)\n", g_active_dataset, g_active_frames);
        fprintf(ftxt, " Source Mode       : %s\n", t->ext_active ? "External Dataset BRAM (PS -> PL)" : "Built-in FPGA Synthetic Generator");
        fprintf(ftxt, " NEO Threshold     : %dx sensitivity\n", sens_x);
        fprintf(ftxt, " Cortical State    : %s\n", t->brain_state);
        fprintf(ftxt, " Dominant Neuron   : %s\n", t->dominant_unit);
        fprintf(ftxt, " Clinical Note     : %s\n", t->clinical_note);
        fprintf(ftxt, "--------------------------------------------------------------------\n");
        fprintf(ftxt, " Total Spikes      : %u\n", t->total_spikes);
        fprintf(ftxt, "   U1 FS-GABA      : %8u spikes (%5.1f%%) | Firing Rate: %3u Hz\n", t->u1_cnt, t->u1_pct, t->u1_hz);
        fprintf(ftxt, "   U2 RS-Glutamate : %8u spikes (%5.1f%%) | Firing Rate: %3u Hz\n", t->u2_cnt, t->u2_pct, t->u2_hz);
        fprintf(ftxt, "   U3 IB-Burster   : %8u spikes (%5.1f%%) | Firing Rate: %3u Hz\n", t->u3_cnt, t->u3_pct, t->u3_hz);
        fprintf(ftxt, " Population Avg    : %u Hz | E/I Ratio (Exc/Inh): %.2f\n", t->avg_hz, t->ei_ratio);
        fprintf(ftxt, "--------------------------------------------------------------------\n");
        fprintf(ftxt, " Per-Electrode Detections (300-3000 Hz AP Bandpass):\n");
        fprintf(ftxt, "   CH0 = %u | CH1 = %u | CH2 = %u | CH3 = %u\n",
                t->ch_cnt[0], t->ch_cnt[1], t->ch_cnt[2], t->ch_cnt[3]);
        fprintf(ftxt, " Hardware Latency  : %.1f us (deterministic FPGA pipeline)\n", t->latency_us);
        fprintf(ftxt, "====================================================================\n");
        fclose(ftxt);
        chmod(txt_path, 0666);
    }
    chmod(csv_path, 0666);
}

static void export_results(const telemetry_t *t, int timestamped)
{
    mkdir(g_results_dir, 0755);

    time_t now = time(NULL);
    struct tm tm_now;
    localtime_r(&now, &tm_now);
    char iso_ts[32], file_ts[32], stem[48];
    strftime(iso_ts, sizeof(iso_ts), "%Y-%m-%d %H:%M:%S", &tm_now);
    strftime(file_ts, sizeof(file_ts), "%Y%m%d_%H%M%S", &tm_now);
    sanitize_stem(g_active_dataset, stem, sizeof(stem));

    char latest_csv[1024], latest_txt[1024];
    snprintf(latest_csv, sizeof(latest_csv), "%s/latest_results.csv", g_results_dir);
    snprintf(latest_txt, sizeof(latest_txt), "%s/latest_results.txt", g_results_dir);
    write_results_pair(t, latest_csv, latest_txt, iso_ts);

    if (timestamped) {
        char ts_csv[1024], ts_txt[1024];
        snprintf(ts_csv, sizeof(ts_csv), "%s/sort_%s_%s.csv", g_results_dir, stem, file_ts);
        snprintf(ts_txt, sizeof(ts_txt), "%s/sort_%s_%s.txt", g_results_dir, stem, file_ts);
        write_results_pair(t, ts_csv, ts_txt, iso_ts);
        scan_saved_results();
        set_toast("Saved CSV+TXT -> results/sort_%s_%s.{csv,txt}", stem, file_ts);
    } else {
        scan_saved_results();
    }
}

static const rect_t R_TAB_LIVE     = { 130, 7,  80, 32 };
static const rect_t R_TAB_RESULTS  = { 216, 7,  98, 32 };
static const rect_t R_TAB_DATASETS = { 320, 7, 108, 32 };
static const rect_t R_TAB_BENCH    = { 434, 7, 116, 32 };
static const rect_t R_BTN_SRC      = { 568, 7, 132, 32 };
static const rect_t R_BTN_SENS     = { 706, 7, 108, 32 };
static const rect_t R_BTN_PAUSE    = { 820, 7,  96, 32 };
static const rect_t R_BTN_RESET    = { 922, 7,  78, 32 };
static const rect_t R_BTN_EXIT     = {1198, 7,  70, 32 };

static const rect_t R_L_SAVE       = { 678, 646, 178, 34 };
static const rect_t R_L_RESULTS    = { 866, 646, 184, 34 };
static const rect_t R_L_DATASETS   = {1060, 646, 182, 34 };

static const rect_t R_R_SAVE       = {  44, 636, 230, 38 };
static const rect_t R_R_RESET      = { 290, 636, 190, 38 };
static const rect_t R_R_BACK_LIVE  = {1020, 636, 216, 38 };

static const rect_t R_D_PREV       = {  44, 636, 150, 36 };
static const rect_t R_D_NEXT       = { 206, 636, 150, 36 };
static const rect_t R_D_REFRESH    = { 370, 636, 146, 36 };
static const rect_t R_D_BENCH_ALL  = { 736, 636, 266, 36 };
static const rect_t R_D_GO_LIVE    = {1016, 636, 220, 36 };

static const rect_t R_B_RUN_ALL    = {  44, 636, 260, 36 };
static const rect_t R_B_EXPORT     = { 320, 636, 260, 36 };
static const rect_t R_B_CLEAR      = { 596, 636, 150, 36 };
static const rect_t R_B_GO_LIVE    = {1016, 636, 220, 36 };

static rect_t ds_card_rect(int slot)
{
    int col = slot / 7;
    int row = slot % 7;
    rect_t r;
    r.x = 44 + col * 604;
    r.y = 114 + row * 68;
    r.w = 588;
    r.h = 60;
    return r;
}

static void render_topbar_and_footer(const telemetry_t *t)
{
    static const int sens_lut[4] = {4, 8, 16, 24};

    draw_rect(0, 0, FB_WIDTH, 47, C_TOPBAR);
    draw_rect(0, 46, FB_WIDTH, 1, C_BORDER_HI);

    draw_text_s(12, 9, C_CYAN, 0, 0, 1, "NS2 LITE-OS");
    draw_text(12, 26, C_TEXT_DIM, "ZCU104 v2.0");

    draw_button(R_TAB_LIVE,     "1:LIVE",      g_tab == TAB_LIVE,     C_BTN_ACTIVE, C_TEXT_PRI);
    draw_button(R_TAB_RESULTS,  "2:RESULTS",   g_tab == TAB_RESULTS,  C_BTN_ACTIVE, C_TEXT_PRI);
    draw_button(R_TAB_DATASETS, "3:DATASETS",  g_tab == TAB_DATASETS, C_BTN_ACTIVE, C_TEXT_PRI);
    draw_button(R_TAB_BENCH,    "4:BENCHMARK", g_tab == TAB_BENCH,    C_BTN_ACTIVE, C_TEXT_PRI);

    char src_lbl[32];
    snprintf(src_lbl, sizeof(src_lbl), "SRC:%s", t->ext_active ? "EXT-DATA" : "BUILTIN");
    draw_button(R_BTN_SRC, src_lbl, t->ext_active, C_BTN_GREEN, C_TEXT_PRI);

    char sens_lbl[32];
    snprintf(sens_lbl, sizeof(sens_lbl), "SENS:%dx", sens_lut[t->eff_sens & 3]);
    draw_button(R_BTN_SENS, sens_lbl, g_soft_sens_en, C_BTN_ACTIVE, C_TEXT_PRI);

    draw_button(R_BTN_PAUSE, g_soft_pause ? "PAUSED" : "RUNNING", g_soft_pause,
                g_soft_pause ? C_BTN_AMBER : C_BTN_GREEN, C_TEXT_PRI);
    draw_button(R_BTN_RESET, "RESET", 0, C_BTN_IDLE, C_TEXT_PRI);

    draw_panel(1086, 7, 104, 32, C_CARD_BG, C_BORDER);
    draw_text(1094, 15, g_mouse_seen ? C_GREEN : C_AMBER,
              g_mouse_seen ? "MOUSE:OK" : "MOUSE:--");

    draw_button(R_BTN_EXIT, "EXIT", 0, C_BTN_RED, C_TEXT_PRI);

    draw_rect(0, 692, FB_WIDTH, 28, C_TOPBAR);
    draw_rect(0, 692, FB_WIDTH, 1, C_BORDER);
    draw_text_clip(14, 698, 92, C_TEXT_SEC, g_toast);
    draw_text(800, 698, C_TEXT_DIM, "PTR:%4u/%4u  XY:(%4d,%3d)  SAVED:%d",
              t->rd_idx, g_ext_len_loaded, g_cur_x, g_cur_y, g_num_saved);
}

static void render_tab_live(const telemetry_t *t)
{
    static const int sens_lut[4] = {4, 8, 16, 24};

    fb_clear_transparent();

    draw_rect(0,   47,  24,   645, C_BG_DARK);
    draw_rect(616, 47,  48,   645, C_BG_DARK);
    draw_rect(1256,47,  24,   645, C_BG_DARK);
    draw_rect(24,  373, 1232, 13,  C_BG_DARK);

    draw_rect(24, 47, 592, 17, C_CARD_BG);
    draw_rect_outline(24, 47, 592, 17, 1, C_BORDER);
    draw_text(30, 48, C_CYAN, "P1: 4-CH BRAIN WAVEFORMS (300-3000Hz AP @ 30.0kSps)");

    draw_rect(24, 64, 62, 300, C_PANEL_BG);
    draw_rect_outline(24, 64, 62, 300, 1, C_BORDER);
    draw_text(30,  72, C_TEXT_DIM, "ELECTR");
    draw_text(30,  97, C_GREEN,    "CH0"); draw_text(30, 113, C_TEXT_DIM, "%u", t->ch_cnt[0]);
    draw_text(30, 167, C_CYAN,     "CH1"); draw_text(30, 183, C_TEXT_DIM, "%u", t->ch_cnt[1]);
    draw_text(30, 237, C_AMBER,    "CH2"); draw_text(30, 253, C_TEXT_DIM, "%u", t->ch_cnt[2]);
    draw_text(30, 307, C_PINK,     "CH3"); draw_text(30, 323, C_TEXT_DIM, "%u", t->ch_cnt[3]);

    draw_rect(24, 364, 592, 9, C_PANEL_BG);
    draw_rect(610, 64, 6, 300, C_PANEL_BG);

    draw_rect(664, 47, 592, 17, C_CARD_BG);
    draw_rect_outline(664, 47, 592, 17, 1, C_BORDER);
    draw_text(670, 48, C_CYAN, "P2: PCA CLUSTER SPACE (PC1 Amp vs PC2 Slope)");

    draw_rect(664, 64, 8, 300, C_PANEL_BG);
    draw_rect(1249, 64, 7, 300, C_PANEL_BG);
    draw_rect(664, 364, 592, 9, C_PANEL_BG);
    draw_text(980, 48, C_GREEN, "U1");
    draw_text(1010,48, C_PINK,  "U2");
    draw_text(1040,48, C_CYAN,  "U3");

    draw_rect(24, 386, 592, 19, C_CARD_BG);
    draw_rect_outline(24, 386, 592, 19, 1, C_BORDER);
    draw_text(30, 388, C_CYAN, "P3: NEURON FIRING RATES (Hz) | POPULATION OUTPUT");

    draw_rect(24, 405, 53, 246, C_PANEL_BG);
    draw_rect_outline(24, 405, 53, 246, 1, C_BORDER);
    draw_text(28, 412, C_TEXT_DIM, "100Hz");
    draw_text(28, 522, C_TEXT_DIM, " 50Hz");
    draw_text(28, 630, C_TEXT_DIM, "  0Hz");

    draw_rect(610, 405, 6, 246, C_PANEL_BG);

    draw_panel(24, 651, 592, 41, C_PANEL_BG, C_BORDER);
    draw_text(92,  655, C_CYAN,  "U1 FS-GABA");
    draw_text(96,  672, C_TEXT_PRI, "%3u Hz", t->u1_hz);
    draw_text(232, 655, C_PINK,  "U2 RS-PYR");
    draw_text(236, 672, C_TEXT_PRI, "%3u Hz", t->u2_hz);
    draw_text(372, 655, C_GREEN, "U3 IB-BRST");
    draw_text(376, 672, C_TEXT_PRI, "%3u Hz", t->u3_hz);
    draw_text(508, 655, C_AMBER, "POP AVG");
    draw_text(512, 672, C_TEXT_PRI, "%3u Hz", t->avg_hz);

    draw_panel(664, 386, 592, 306, C_PANEL_BG, C_BORDER_HI);
    draw_rect(665, 387, 590, 22, C_CARD_BG);
    draw_text(674, 390, C_CYAN, "P4: BRAIN SIGNAL DETECTED & SORTING TELEMETRY");

    draw_panel(676, 414, 568, 28, C_CARD_SEL, t->state_color);
    draw_text(686, 420, t->state_color, "BRAIN STATE: %s", t->brain_state);

    draw_text(678, 448, C_TEXT_SEC, "Dataset:");
    draw_text_clip(750, 448, 36, C_TEXT_PRI, g_active_dataset);
    draw_text(1056, 448, C_TEXT_DIM, "[%d frm]", g_active_frames);

    draw_text(678, 468, C_TEXT_DIM,
              "Band:300-3000Hz  NEO:%dx  Lat:%.1fus  Dom:",
              sens_lut[t->eff_sens & 3], t->latency_us);
    draw_text_clip(1048, 468, 24, C_AMBER, t->dominant_unit);

    draw_panel(676, 490, 568, 92, C_CARD_BG, C_BORDER);
    draw_text(684, 495, C_CYAN,  "U1 FS-GABA (Inhib) : %7u (%5.1f%%) | %3u Hz",
              t->u1_cnt, t->u1_pct, t->u1_hz);
    draw_progress_bar(1076, 497, 156, 12, t->u1_pct / 100.0f, C_CYAN, C_BG_DARK);

    draw_text(684, 521, C_PINK,  "U2 RS-Glut (Pyram) : %7u (%5.1f%%) | %3u Hz",
              t->u2_cnt, t->u2_pct, t->u2_hz);
    draw_progress_bar(1076, 523, 156, 12, t->u2_pct / 100.0f, C_PINK, C_BG_DARK);

    draw_text(684, 547, C_GREEN, "U3 IB-Burst(Cortex): %7u (%5.1f%%) | %3u Hz",
              t->u3_cnt, t->u3_pct, t->u3_hz);
    draw_progress_bar(1076, 549, 156, 12, t->u3_pct / 100.0f, C_GREEN, C_BG_DARK);

    draw_panel(676, 588, 568, 50, C_CARD_BG, C_BORDER);
    draw_text(684, 593, C_TEXT_PRI, "TOTAL SPIKES: %-8u | E/I Ratio: %.2f | Underrun:%d",
              t->total_spikes, t->ei_ratio, t->underrun);
    draw_text(684, 613, C_TEXT_SEC, "Electrodes -> CH0:%-6u CH1:%-6u CH2:%-6u CH3:%-6u",
              t->ch_cnt[0], t->ch_cnt[1], t->ch_cnt[2], t->ch_cnt[3]);

    draw_button(R_L_SAVE,     "SAVE RESULTS CSV", 0, C_BTN_GREEN, C_TEXT_PRI);
    draw_button(R_L_RESULTS,  "FULL ANALYSIS ->", 0, C_BTN_IDLE,  C_TEXT_PRI);
    draw_button(R_L_DATASETS, "LOAD DATASET ->",  0, C_BTN_IDLE,  C_TEXT_PRI);

    render_topbar_and_footer(t);
}

static void render_tab_results(const telemetry_t *t)
{
    static const int sens_lut[4] = {4, 8, 16, 24};
    fb_fill_opaque(C_BG_DARK);

    draw_panel(24, 58, 1232, 626, C_PANEL_BG, C_BORDER);
    draw_text_s(44, 70, C_CYAN, 0, 0, 1, "SPIKE SORTING ALGORITHM RESULTS & ELECTROPHYSIOLOGY REPORT");
    draw_text(44, 90, C_TEXT_SEC, "Active Dataset: %s (%d frames @ 30.000 kSps) | Mode: %s | NEO: %dx",
              g_active_dataset, g_active_frames,
              t->ext_active ? "External BRAM Replay" : "Built-in FPGA Generator",
              sens_lut[t->eff_sens & 3]);

    draw_panel(44, 114, 286, 78, C_CARD_BG, C_BORDER_HI);
    draw_text(58, 122, C_TEXT_DIM, "TOTAL DETECTED SPIKES");
    draw_text_s(58, 144, C_CYAN, 0, 0, 2, "%u", t->total_spikes);

    draw_panel(346, 114, 286, 78, C_CARD_BG, C_BORDER);
    draw_text(360, 122, C_TEXT_DIM, "POPULATION FIRING AVG");
    draw_text_s(360, 144, C_GREEN, 0, 0, 2, "%u Hz", t->avg_hz);

    draw_panel(648, 114, 286, 78, C_CARD_BG, C_BORDER);
    draw_text(662, 122, C_TEXT_DIM, "E/I BALANCE (EXC / INH)");
    draw_text_s(662, 144, C_AMBER, 0, 0, 2, "%.2f", t->ei_ratio);

    draw_panel(950, 114, 286, 78, C_CARD_BG, C_BORDER);
    draw_text(964, 122, C_TEXT_DIM, "FPGA PIPELINE LATENCY");
    draw_text_s(964, 144, C_PINK, 0, 0, 2, "%.1f us", t->latency_us);

    draw_panel(44, 206, 610, 240, C_CARD_BG, C_BORDER);
    draw_text(58, 214, C_CYAN, "CLUSTER CLASSIFICATION BREAKDOWN (Online L1 Feature Sorter)");

    draw_text(58, 242, C_CYAN,  "U1 Fast-Spiking GABA Interneuron  : %8u spk (%5.1f%%)  [%3u Hz]",
              t->u1_cnt, t->u1_pct, t->u1_hz);
    draw_progress_bar(58, 262, 578, 18, t->u1_pct / 100.0f, C_CYAN, C_BG_DARK);

    draw_text(58, 294, C_PINK,  "U2 Regular-Spiking Glut Pyramidal : %8u spk (%5.1f%%)  [%3u Hz]",
              t->u2_cnt, t->u2_pct, t->u2_hz);
    draw_progress_bar(58, 314, 578, 18, t->u2_pct / 100.0f, C_PINK, C_BG_DARK);

    draw_text(58, 346, C_GREEN, "U3 Intrinsic-Bursting Cortical    : %8u spk (%5.1f%%)  [%3u Hz]",
              t->u3_cnt, t->u3_pct, t->u3_hz);
    draw_progress_bar(58, 366, 578, 18, t->u3_pct / 100.0f, C_GREEN, C_BG_DARK);

    uint32_t ch_sum = t->ch_cnt[0] + t->ch_cnt[1] + t->ch_cnt[2] + t->ch_cnt[3];
    if (ch_sum == 0) ch_sum = 1;
    draw_text(58, 398, C_TEXT_PRI, "Per-Electrode Share: CH0=%.1f%%  CH1=%.1f%%  CH2=%.1f%%  CH3=%.1f%%",
              100.0f * t->ch_cnt[0] / ch_sum, 100.0f * t->ch_cnt[1] / ch_sum,
              100.0f * t->ch_cnt[2] / ch_sum, 100.0f * t->ch_cnt[3] / ch_sum);
    draw_text(58, 420, C_TEXT_SEC, "Raw Counts: CH0=%u | CH1=%u | CH2=%u | CH3=%u",
              t->ch_cnt[0], t->ch_cnt[1], t->ch_cnt[2], t->ch_cnt[3]);

    draw_panel(44, 458, 610, 164, C_CARD_SEL, t->state_color);
    draw_text(58, 468, t->state_color, "BRAIN SIGNAL INTERPRETATION: %s", t->brain_state);
    draw_text(58, 494, C_TEXT_PRI, "Dominant Putative Cell Type: %s", t->dominant_unit);
    draw_text_clip(58, 518, 72, C_TEXT_SEC, t->clinical_note);
    draw_text(58, 546, C_TEXT_DIM, "Signal Chain: 30kSps 16b -> 15-Tap BPF (300-3000Hz) -> NEO Energy");
    draw_text(58, 566, C_TEXT_DIM, "-> 64-Sample Aligned Window -> PC1/PC2/Peak/Width -> 3-Unit Centroid");
    draw_text(58, 590, C_GREEN,    "Results auto-saved in: ~/neural_spike_hdmi/results/ (SSH ls / scp)");

    draw_panel(672, 206, 564, 416, C_CARD_BG, C_BORDER);
    draw_text(686, 214, C_CYAN, "SAVED RESULT FILES ON SD CARD (%d files)", g_num_saved);
    draw_text(686, 234, C_TEXT_DIM, "Path: %s", g_results_dir);
    draw_rect(686, 254, 536, 1, C_BORDER);

    int show = (g_num_saved > 16) ? 16 : g_num_saved;
    for (int i = 0; i < show; ++i) {
        draw_text_clip(692, 264 + i * 21, 64,
                       ends_with_ci(g_saved_files[i], ".csv") ? C_GREEN : C_TEXT_SEC,
                       g_saved_files[i]);
    }
    if (g_num_saved == 0) {
        draw_text(692, 280, C_AMBER, "Click EXPORT CSV + TXT REPORT below to save.");
    }

    draw_button(R_R_SAVE,      "EXPORT CSV + TXT REPORT", 1, C_BTN_GREEN,  C_TEXT_PRI);
    draw_button(R_R_RESET,     "RESET COUNTERS",          0, C_BTN_IDLE,   C_TEXT_PRI);
    draw_button(R_R_BACK_LIVE, "BACK TO LIVE GRAPHS ->",  0, C_BTN_ACTIVE, C_TEXT_PRI);

    render_topbar_and_footer(t);
}

static void render_tab_datasets(const telemetry_t *t)
{
    fb_fill_opaque(C_BG_DARK);

    draw_panel(24, 58, 1232, 626, C_PANEL_BG, C_BORDER);
    draw_text_s(44, 70, C_CYAN, 0, 0, 1, "NEURAL BENCHMARK DATASET BROWSER (CLICK ANY DATASET TO LOAD -> FPGA BRAM)");
    draw_text(44, 90, C_TEXT_SEC, "Folder: %s | Found: %d datasets | Currently Active: %s (%d frames)",
              g_datasets_dir, g_num_datasets - 1, g_active_dataset, g_active_frames);

    int total_pages = (g_num_datasets + 13) / 14;
    if (total_pages < 1) total_pages = 1;
    if (g_ds_page >= total_pages) g_ds_page = total_pages - 1;
    if (g_ds_page < 0) g_ds_page = 0;

    int start_idx = g_ds_page * 14;
    for (int slot = 0; slot < 14; ++slot) {
        int idx = start_idx + slot;
        if (idx >= g_num_datasets) break;
        rect_t r = ds_card_rect(slot);
        int is_sel = (idx == g_selected_ds_idx);
        int hover  = pt_in_rect(g_cur_x, g_cur_y, r);
        uint16_t bg = is_sel ? C_CARD_SEL : (hover ? C_BTN_HOVER : C_CARD_BG);
        uint16_t bd = is_sel ? C_CYAN : (hover ? C_BORDER_HI : C_BORDER);

        draw_panel(r.x, r.y, r.w, r.h, bg, bd);
        draw_text(r.x + 12, r.y + 8, is_sel ? C_CYAN : C_TEXT_PRI, "%2d.", idx + 1);
        draw_text_clip(r.x + 44, r.y + 8, 52, is_sel ? C_CYAN : C_TEXT_PRI, g_datasets[idx].name);
        draw_text(r.x + 44, r.y + 32, C_TEXT_DIM,
                  g_datasets[idx].is_builtin ?
                  "Continuous RTL 4-channel generator (Click to activate)" :
                  "%d frames (%.1f ms @ 30kSps, looped in BRAM)  %s",
                  g_datasets[idx].frames, (float)g_datasets[idx].frames / 30.0f,
                  is_sel ? "[ACTIVE]" : "[CLICK TO LOAD]");
    }

    draw_panel(44, 594, 1192, 34, C_CARD_BG, C_BORDER);
    draw_text(58, 603, C_GREEN, "LIVE PREVIEW -> Total:%u  |  U1:%u (%uHz)  U2:%u (%uHz)  U3:%u (%uHz)  |  %s",
              t->total_spikes, t->u1_cnt, t->u1_hz, t->u2_cnt, t->u2_hz, t->u3_cnt, t->u3_hz, t->brain_state);

    char pglbl[32];
    snprintf(pglbl, sizeof(pglbl), "PAGE %d/%d", g_ds_page + 1, total_pages);
    draw_button(R_D_PREV,      "<< PREV PAGE", 0, C_BTN_IDLE, C_TEXT_PRI);
    draw_button(R_D_NEXT,      "NEXT PAGE >>", 0, C_BTN_IDLE, C_TEXT_PRI);
    draw_button(R_D_REFRESH,   "RESCAN DIR",   0, C_BTN_IDLE, C_TEXT_PRI);
    draw_text(538, 646, C_TEXT_SEC, "%s", pglbl);
    draw_button(R_D_BENCH_ALL, "AUTO-TEST ALL DATASETS ->", g_bench_running, C_BTN_GREEN, C_TEXT_PRI);
    draw_button(R_D_GO_LIVE,   "OPEN LIVE GRAPHS ->", 1, C_BTN_ACTIVE, C_TEXT_PRI);

    render_topbar_and_footer(t);
}

static void record_bench_entry(int ds_idx, const telemetry_t *t)
{
    if (ds_idx < 0 || ds_idx >= g_num_datasets) return;
    int slot = -1;
    for (int i = 0; i < g_num_bench; ++i) {
        if (g_bench[i].ds_idx == ds_idx) { slot = i; break; }
    }
    if (slot < 0) {
        if (g_num_bench >= MAX_BENCH) return;
        slot = g_num_bench++;
    }
    bench_row_t *b = &g_bench[slot];
    b->ds_idx       = ds_idx;
    snprintf(b->name, sizeof(b->name), "%s", g_datasets[ds_idx].name);
    b->total_spikes = t->total_spikes;
    b->u1_pct       = t->u1_pct;
    b->u2_pct       = t->u2_pct;
    b->u3_pct       = t->u3_pct;
    b->avg_hz       = t->avg_hz;
    b->ei_ratio     = t->ei_ratio;
    snprintf(b->state_short, sizeof(b->state_short), "%s", t->brain_state);
    b->state_col    = t->state_color;
}

static void export_benchmark_suite(void)
{
    if (g_num_bench == 0) {
        set_toast("No benchmark rows yet: click RUN ALL BENCHMARKS first.");
        return;
    }
    mkdir(g_results_dir, 0755);
    char csv_p[1024], txt_p[1024];
    snprintf(csv_p, sizeof(csv_p), "%s/benchmark_suite_summary.csv", g_results_dir);
    snprintf(txt_p, sizeof(txt_p), "%s/benchmark_suite_report.txt",  g_results_dir);

    FILE *fc = fopen(csv_p, "w");
    if (fc) {
        fprintf(fc, "dataset,total_spikes,u1_pct,u2_pct,u3_pct,avg_hz,ei_ratio,cortical_state\n");
        for (int i = 0; i < g_num_bench; ++i) {
            const bench_row_t *b = &g_bench[i];
            fprintf(fc, "\"%s\",%u,%.1f,%.1f,%.1f,%u,%.2f,\"%s\"\n",
                    b->name, b->total_spikes, b->u1_pct, b->u2_pct, b->u3_pct,
                    b->avg_hz, b->ei_ratio, b->state_short);
        }
        fclose(fc);
        chmod(csv_p, 0666);
    }

    FILE *ft = fopen(txt_p, "w");
    if (ft) {
        fprintf(ft, "========================================================================================\n");
        fprintf(ft, " NEURAL SPIKE LITE-OS — MULTI-DATASET HARDWARE BENCHMARK SUITE REPORT\n");
        fprintf(ft, "========================================================================================\n");
        fprintf(ft, "%-36s %9s %6s %6s %6s %6s %5s  %s\n",
                "DATASET", "SPIKES", "U1%", "U2%", "U3%", "AVG_HZ", "E/I", "CORTICAL STATE");
        fprintf(ft, "----------------------------------------------------------------------------------------\n");
        for (int i = 0; i < g_num_bench; ++i) {
            const bench_row_t *b = &g_bench[i];
            fprintf(ft, "%-36.36s %9u %5.1f%% %5.1f%% %5.1f%% %5u  %5.2f  %s\n",
                    b->name, b->total_spikes, b->u1_pct, b->u2_pct, b->u3_pct,
                    b->avg_hz, b->ei_ratio, b->state_short);
        }
        fprintf(ft, "========================================================================================\n");
        fclose(ft);
        chmod(txt_p, 0666);
    }
    scan_saved_results();
    set_toast("Saved %d benchmark rows -> results/benchmark_suite_summary.csv", g_num_bench);
}

static void start_benchmark_suite(void)
{
    scan_datasets();
    if (g_num_datasets <= 0) return;
    g_num_bench = 0;
    g_bench_running = 1;
    g_bench_idx = 0;
    g_tab = TAB_BENCH;
    activate_dataset_entry(0);
    g_bench_t0_ms = monotonic_ms();
    set_toast("Benchmarking 1/%d: %s...", g_num_datasets, g_datasets[0].name);
}

static void step_benchmark_suite(const telemetry_t *t)
{
    if (!g_bench_running) return;
    int64_t elapsed = monotonic_ms() - g_bench_t0_ms;

    record_bench_entry(g_bench_idx, t);

    if (elapsed >= 1300) {
        g_bench_idx++;
        if (g_bench_idx >= g_num_datasets) {
            g_bench_running = 0;
            export_benchmark_suite();
        } else {
            activate_dataset_entry(g_bench_idx);
            g_bench_t0_ms = monotonic_ms();
            set_toast("Benchmarking %d/%d: %s...", g_bench_idx + 1, g_num_datasets,
                      g_datasets[g_bench_idx].name);
        }
    }
}

static rect_t bench_row_rect(int row)
{
    rect_t r;
    r.x = 44;
    r.y = 148 + row * 34;
    r.w = 1192;
    r.h = 30;
    return r;
}

static void render_tab_bench(const telemetry_t *t)
{
    fb_fill_opaque(C_BG_DARK);
    draw_panel(24, 58, 1232, 626, C_PANEL_BG, C_BORDER);

    draw_text_s(44, 70, C_CYAN, 0, 0, 1, "MULTI-DATASET SPIKE SORTING BENCHMARK & COMPARISON MATRIX");
    if (g_bench_running) {
        float frac = (float)(g_bench_idx + 1) / (float)(g_num_datasets > 0 ? g_num_datasets : 1);
        draw_text(44, 92, C_AMBER, "RUNNING HARDWARE TEST %d / %d : %s",
                  g_bench_idx + 1, g_num_datasets, g_datasets[g_bench_idx].name);
        draw_progress_bar(720, 92, 516, 16, frac, C_GREEN, C_BG_DARK);
    } else {
        draw_text(44, 92, C_TEXT_SEC,
                  "Tested: %d datasets | Click RUN ALL to benchmark every dataset on FPGA or click any row to inspect LIVE.",
                  g_num_bench);
    }

    draw_panel(44, 118, 1192, 26, C_CARD_BG, C_BORDER_HI);
    draw_text(52,  123, C_CYAN, "DATASET FILE");
    draw_text(388, 123, C_CYAN, "SPIKES");
    draw_text(476, 123, C_CYAN, "U1(FS)");
    draw_text(552, 123, C_CYAN, "U2(RS)");
    draw_text(628, 123, C_CYAN, "U3(IB)");
    draw_text(704, 123, C_CYAN, "AVG HZ");
    draw_text(780, 123, C_CYAN, "E/I");
    draw_text(846, 123, C_CYAN, "DETECTED BRAIN SIGNAL STATE");

    int max_rows = (g_num_bench > 13) ? 13 : g_num_bench;
    for (int i = 0; i < max_rows; ++i) {
        const bench_row_t *b = &g_bench[i];
        rect_t r = bench_row_rect(i);
        int is_act = (b->ds_idx == g_selected_ds_idx);
        int hover  = pt_in_rect(g_cur_x, g_cur_y, r);
        draw_panel(r.x, r.y, r.w, r.h,
                   is_act ? C_CARD_SEL : (hover ? C_BTN_HOVER : C_CARD_BG),
                   is_act ? C_CYAN : C_BORDER);

        draw_text_clip(r.x + 8, r.y + 7, 40, is_act ? C_CYAN : C_TEXT_PRI, b->name);
        draw_text(388, r.y + 7, C_TEXT_PRI, "%7u", b->total_spikes);
        draw_text(476, r.y + 7, C_CYAN,     "%5.1f%%", b->u1_pct);
        draw_text(552, r.y + 7, C_PINK,     "%5.1f%%", b->u2_pct);
        draw_text(628, r.y + 7, C_GREEN,    "%5.1f%%", b->u3_pct);
        draw_text(704, r.y + 7, C_AMBER,    "%4uHz",   b->avg_hz);
        draw_text(780, r.y + 7, C_TEXT_SEC, "%4.2f",   b->ei_ratio);
        draw_text_clip(846, r.y + 7, 46, b->state_col, b->state_short);
    }

    if (g_num_bench == 0) {
        draw_panel(160, 260, 960, 120, C_CARD_BG, C_BORDER_HI);
        draw_text(200, 290, C_TEXT_PRI, "No datasets benchmarked in this session yet.");
        draw_text(200, 320, C_GREEN,    "Click [RUN ALL 11 BENCHMARKS] below to sort every dataset sequentially on FPGA");
        draw_text(200, 344, C_TEXT_SEC, "and auto-save results/benchmark_suite_summary.csv to the SD card!");
    }

    draw_button(R_B_RUN_ALL, g_bench_running ? "STOP BENCHMARK" : "RUN ALL 11 BENCHMARKS",
                g_bench_running, g_bench_running ? C_BTN_RED : C_BTN_GREEN, C_TEXT_PRI);
    draw_button(R_B_EXPORT,  "EXPORT BENCHMARK CSV+TXT", 0, C_BTN_ACTIVE, C_TEXT_PRI);
    draw_button(R_B_CLEAR,   "CLEAR TABLE",              0, C_BTN_IDLE,   C_TEXT_PRI);
    draw_button(R_B_GO_LIVE, "OPEN LIVE GRAPHS ->",      1, C_BTN_ACTIVE, C_TEXT_PRI);

    render_topbar_and_footer(t);
}

static void handle_click(int cx, int cy, const telemetry_t *t)
{

    if (pt_in_rect(cx, cy, R_TAB_LIVE))     { g_tab = TAB_LIVE;     return; }
    if (pt_in_rect(cx, cy, R_TAB_RESULTS))  { scan_saved_results(); g_tab = TAB_RESULTS;  return; }
    if (pt_in_rect(cx, cy, R_TAB_DATASETS)) { scan_datasets();      g_tab = TAB_DATASETS; return; }
    if (pt_in_rect(cx, cy, R_TAB_BENCH))    { g_tab = TAB_BENCH;    return; }

    if (pt_in_rect(cx, cy, R_BTN_SRC)) {
        g_force_builtin = !g_force_builtin;
        if (!g_force_builtin) {
            uint32_t c = reg_rd(REG_CTRL);
            if (!(c & CTRL_EXT_EN)) {

                if (g_selected_ds_idx > 0 && g_selected_ds_idx < g_num_datasets) {
                    activate_dataset_entry(g_selected_ds_idx);
                    return;
                } else if (g_num_datasets > 1) {
                    activate_dataset_entry(1);
                    return;
                }
            }
        }
        push_fb_ctrl(1, 1, 0);
        set_toast("Source toggled -> %s", g_force_builtin ? "BUILTIN FPGA GEN" : "EXTERNAL DATASET BRAM");
        return;
    }

    if (pt_in_rect(cx, cy, R_BTN_SENS)) {
        g_soft_sens_en = 1;
        g_soft_sens_sel = (g_soft_sens_sel + 1) & 3;
        push_fb_ctrl(1, 1, 0);
        static const int sl[4] = {4, 8, 16, 24};
        set_toast("NEO Spike Threshold Sensitivity -> %dx", sl[g_soft_sens_sel]);
        return;
    }

    if (pt_in_rect(cx, cy, R_BTN_PAUSE)) {
        g_soft_pause = !g_soft_pause;
        push_fb_ctrl(1, 1, 0);
        set_toast(g_soft_pause ? "Pipeline PAUSED (inspect current clusters/waveforms)." : "Pipeline RESUMED.");
        return;
    }

    if (pt_in_rect(cx, cy, R_BTN_RESET)) {
        pulse_hardware_reset();
        return;
    }

    if (pt_in_rect(cx, cy, R_BTN_EXIT)) {
        export_results(t, 1);
        g_running = 0;
        return;
    }

    if (g_tab == TAB_LIVE) {
        if (pt_in_rect(cx, cy, R_L_SAVE))     { export_results(t, 1); return; }
        if (pt_in_rect(cx, cy, R_L_RESULTS))  { scan_saved_results(); g_tab = TAB_RESULTS; return; }
        if (pt_in_rect(cx, cy, R_L_DATASETS)) { scan_datasets(); g_tab = TAB_DATASETS; return; }
    } else if (g_tab == TAB_RESULTS) {
        if (pt_in_rect(cx, cy, R_R_SAVE))      { export_results(t, 1); return; }
        if (pt_in_rect(cx, cy, R_R_RESET))     { pulse_hardware_reset(); return; }
        if (pt_in_rect(cx, cy, R_R_BACK_LIVE)) { g_tab = TAB_LIVE; return; }
    } else if (g_tab == TAB_DATASETS) {
        if (pt_in_rect(cx, cy, R_D_PREV))      { if (g_ds_page > 0) g_ds_page--; return; }
        if (pt_in_rect(cx, cy, R_D_NEXT))      { g_ds_page++; return; }
        if (pt_in_rect(cx, cy, R_D_REFRESH))   { scan_datasets(); set_toast("Rescanned %s (%d datasets).", g_datasets_dir, g_num_datasets - 1); return; }
        if (pt_in_rect(cx, cy, R_D_BENCH_ALL)) { start_benchmark_suite(); return; }
        if (pt_in_rect(cx, cy, R_D_GO_LIVE))   { g_tab = TAB_LIVE; return; }

        int start_idx = g_ds_page * 14;
        for (int slot = 0; slot < 14; ++slot) {
            int idx = start_idx + slot;
            if (idx >= g_num_datasets) break;
            if (pt_in_rect(cx, cy, ds_card_rect(slot))) {
                g_bench_running = 0;
                activate_dataset_entry(idx);
                return;
            }
        }
    } else if (g_tab == TAB_BENCH) {
        if (pt_in_rect(cx, cy, R_B_RUN_ALL)) {
            if (g_bench_running) {
                g_bench_running = 0;
                set_toast("Benchmark suite stopped (%d datasets recorded).", g_num_bench);
            } else {
                start_benchmark_suite();
            }
            return;
        }
        if (pt_in_rect(cx, cy, R_B_EXPORT))  { export_benchmark_suite(); return; }
        if (pt_in_rect(cx, cy, R_B_CLEAR))   { g_num_bench = 0; set_toast("Benchmark table cleared."); return; }
        if (pt_in_rect(cx, cy, R_B_GO_LIVE)) { g_tab = TAB_LIVE; return; }

        int max_rows = (g_num_bench > 13) ? 13 : g_num_bench;
        for (int i = 0; i < max_rows; ++i) {
            if (pt_in_rect(cx, cy, bench_row_rect(i))) {
                g_bench_running = 0;
                activate_dataset_entry(g_bench[i].ds_idx);
                g_tab = TAB_LIVE;
                return;
            }
        }
    }
}

#define EVDEV_TEST_BIT(bit, arr) \
    ((((arr)[(bit) / (8 * sizeof(unsigned long))]) >> ((bit) % (8 * sizeof(unsigned long)))) & 1UL)

static int is_evdev_mouse_fd(int fd)
{
    unsigned long ev_bits[(EV_MAX / (8 * sizeof(unsigned long))) + 1];
    unsigned long rel_bits[(REL_MAX / (8 * sizeof(unsigned long))) + 1];
    memset(ev_bits, 0, sizeof(ev_bits));
    memset(rel_bits, 0, sizeof(rel_bits));

    if (ioctl(fd, EVIOCGBIT(0, sizeof(ev_bits)), ev_bits) < 0)
        return 0;
    if (!EVDEV_TEST_BIT(EV_REL, ev_bits))
        return 0;
    if (ioctl(fd, EVIOCGBIT(EV_REL, sizeof(rel_bits)), rel_bits) < 0)
        return 0;
    return EVDEV_TEST_BIT(REL_X, rel_bits) && EVDEV_TEST_BIT(REL_Y, rel_bits);
}

static int try_open_evdev_dir(const char *dir_path, char *out_path, size_t out_sz)
{
    DIR *d = opendir(dir_path);
    if (!d)
        return -1;

    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        size_t len = strlen(de->d_name);
        if (len <= 12 || strcmp(de->d_name + len - 12, "-event-mouse") != 0)
            continue;

        char full[512];
        snprintf(full, sizeof(full), "%s/%s", dir_path, de->d_name);
        int fd = open(full, O_RDONLY | O_NONBLOCK);
        if (fd >= 0) {
            if (is_evdev_mouse_fd(fd)) {
                char *resolved = realpath(full, NULL);
                const char *src = resolved ? resolved : full;
                snprintf(out_path, out_sz, "%.*s", (int)(out_sz > 0 ? out_sz - 1 : 0), src);
                free(resolved);
                closedir(d);
                return fd;
            }
            close(fd);
        }
    }
    closedir(d);
    return -1;
}

static int open_usb_mouse_device(char *out_path, size_t out_sz, int *is_evdev)
{
    int fd = try_open_evdev_dir("/dev/input/by-id", out_path, out_sz);
    if (fd >= 0) {
        *is_evdev = 1;
        return fd;
    }

    fd = try_open_evdev_dir("/dev/input/by-path", out_path, out_sz);
    if (fd >= 0) {
        *is_evdev = 1;
        return fd;
    }

    for (int idx = 0; idx < 16; ++idx) {
        char cand[64];
        snprintf(cand, sizeof(cand), "/dev/input/event%d", idx);
        fd = open(cand, O_RDONLY | O_NONBLOCK);
        if (fd >= 0) {
            if (is_evdev_mouse_fd(fd)) {
                snprintf(out_path, out_sz, "%s", cand);
                *is_evdev = 1;
                return fd;
            }
            close(fd);
        }
    }

    fd = open("/dev/input/mice", O_RDONLY | O_NONBLOCK);
    if (fd >= 0) {
        snprintf(out_path, out_sz, "/dev/input/mice");
        *is_evdev = 0;
        return fd;
    }

    snprintf(out_path, out_sz, "none");
    *is_evdev = 0;
    return -1;
}

static void poll_usb_mouse(const telemetry_t *t, time_t now)
{
    static time_t last_probe = 0;
    if (g_mice_fd < 0) {
        if (now - last_probe >= 1) {
            last_probe = now;
            g_mice_fd = open_usb_mouse_device(g_mouse_dev_path, sizeof(g_mouse_dev_path), &g_mouse_is_evdev);
            if (g_mice_fd >= 0) {
                g_mouse_seen = 1;
                set_toast("J96 USB Mouse connected (%s: %s).",
                          g_mouse_is_evdev ? "evdev" : "ps2", g_mouse_dev_path);
            }
        }
        return;
    }

    int moved = 0;
    int disconnected = 0;

    if (g_mouse_is_evdev) {
        struct input_event ev;
        ssize_t n;
        while ((n = read(g_mice_fd, &ev, sizeof(ev))) == (ssize_t)sizeof(ev)) {
            g_mouse_seen = 1;
            if (ev.type == EV_REL) {
                if (ev.code == REL_X) {
                    g_cur_x += ev.value;
                    moved = 1;
                } else if (ev.code == REL_Y) {
                    g_cur_y += ev.value;
                    moved = 1;
                }
                if (g_cur_x < 0) g_cur_x = 0;
                if (g_cur_x >= FB_WIDTH)  g_cur_x = FB_WIDTH - 1;
                if (g_cur_y < 0) g_cur_y = 0;
                if (g_cur_y >= FB_HEIGHT) g_cur_y = FB_HEIGHT - 1;
            } else if (ev.type == EV_KEY && ev.code == BTN_LEFT) {
                g_mouse_btn = ev.value ? 1 : 0;
                if (g_mouse_btn && !g_prev_btn) {
                    if (moved) {
                        reg_wr(REG_CURSOR_POS, ((uint32_t)g_cur_y << 16) | (uint32_t)g_cur_x);
                        moved = 0;
                    }
                    handle_click(g_cur_x, g_cur_y, t);
                }
                g_prev_btn = g_mouse_btn;
            }
        }
        if (n == 0 || (n < 0 && errno != EAGAIN && errno != EWOULDBLOCK))
            disconnected = 1;
    } else {
        uint8_t pkt[3];
        ssize_t n;
        while ((n = read(g_mice_fd, pkt, 3)) == 3) {
            g_mouse_seen = 1;
            g_mouse_btn = pkt[0] & 0x07;
            int dx = (int)(signed char)pkt[1];
            int dy = (int)(signed char)pkt[2];

            g_cur_x += dx;
            g_cur_y -= dy;
            if (g_cur_x < 0) g_cur_x = 0;
            if (g_cur_x >= FB_WIDTH)  g_cur_x = FB_WIDTH - 1;
            if (g_cur_y < 0) g_cur_y = 0;
            if (g_cur_y >= FB_HEIGHT) g_cur_y = FB_HEIGHT - 1;
            moved = 1;

            if ((g_mouse_btn & 1) && !(g_prev_btn & 1)) {
                handle_click(g_cur_x, g_cur_y, t);
            }
            g_prev_btn = g_mouse_btn;
        }
        if (n == 0 || (n < 0 && errno != EAGAIN && errno != EWOULDBLOCK))
            disconnected = 1;
    }

    if (disconnected) {
        close(g_mice_fd);
        g_mice_fd = -1;
        g_mouse_seen = 0;
        snprintf(g_mouse_dev_path, sizeof(g_mouse_dev_path), "none");
        set_toast("USB Mouse disconnected - waiting hotplug on J96...");
    }
    if (moved) {
        reg_wr(REG_CURSOR_POS, ((uint32_t)g_cur_y << 16) | (uint32_t)g_cur_x);
    }
}

static void poll_keyboard(const telemetry_t *t)
{
    char ch;
    while (read(STDIN_FILENO, &ch, 1) == 1) {
        switch (tolower((unsigned char)ch)) {
            case '1': g_tab = TAB_LIVE; break;
            case '2': scan_saved_results(); g_tab = TAB_RESULTS; break;
            case '3': scan_datasets(); g_tab = TAB_DATASETS; break;
            case '4': g_tab = TAB_BENCH; break;
            case 'a': start_benchmark_suite(); break;
            case 'p':
            case ' ':
                g_soft_pause = !g_soft_pause;
                push_fb_ctrl(1, 1, 0);
                set_toast(g_soft_pause ? "PAUSED (keyboard)" : "RUNNING (keyboard)");
                break;
            case 'r':
                pulse_hardware_reset();
                break;
            case 's':
                g_soft_sens_en = 1;
                g_soft_sens_sel = (g_soft_sens_sel + 1) & 3;
                push_fb_ctrl(1, 1, 0);
                break;
            case 'b':
                g_force_builtin = !g_force_builtin;
                push_fb_ctrl(1, 1, 0);
                break;
            case 'e':
                export_results(t, 1);
                break;
            case 'q':
                export_results(t, 1);
                g_running = 0;
                break;
            default:
                break;
        }
    }
}

int main(int argc, char **argv)
{
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <fb_phys_addr_hex> [workdir] [active_dataset_name] [active_frames]\n", argv[0]);
        return 1;
    }

    uint32_t fb_phys = (uint32_t)strtoul(argv[1], NULL, 0);
    if (argc >= 3 && argv[2][0] != '\0')
        snprintf(g_workdir, sizeof(g_workdir), "%s", argv[2]);
    if (argc >= 4 && argv[3][0] != '\0')
        snprintf(g_active_dataset, sizeof(g_active_dataset), "%s", argv[3]);
    if (argc >= 5 && argv[4][0] != '\0') {
        int f = atoi(argv[4]);
        if (f > 0) { g_active_frames = f; g_ext_len_loaded = (uint32_t)f; }
    }

    snprintf(g_datasets_dir, sizeof(g_datasets_dir), "%s/datasets", g_workdir);
    snprintf(g_results_dir,  sizeof(g_results_dir),  "%s/results",  g_workdir);
    mkdir(g_datasets_dir, 0755);
    mkdir(g_results_dir,  0755);

    signal(SIGINT,  handle_sig);
    signal(SIGTERM, handle_sig);
    init_palette();
    setup_stdin_nonblock();

    g_mem_fd = open("/dev/mem", O_RDWR | O_SYNC);
    if (g_mem_fd < 0) {
        perror("open /dev/mem (run with sudo)");
        restore_stdin();
        return 1;
    }

    void *axi_map = mmap(NULL, NS2_AXI_MAP_SIZE, PROT_READ | PROT_WRITE, MAP_SHARED,
                         g_mem_fd, NS2_AXI_BASE_PHYS);
    if (axi_map == MAP_FAILED) {
        perror("mmap AXI 0x80000000");
        close(g_mem_fd);
        restore_stdin();
        return 1;
    }
    g_axi = (volatile uint32_t *)axi_map;

    uint32_t ver = reg_rd(REG_VERSION_ID);
    printf("[OS] AXI VERSION_ID = 0x%08X\n", ver);
    if (ver != NS2_VERSION_OS) {
        fprintf(stderr, "[OS] ERROR: Bitstream does not support Lite-OS overlay (expected 0x%08X, got 0x%08X)\n",
                NS2_VERSION_OS, ver);
        munmap(axi_map, NS2_AXI_MAP_SIZE);
        close(g_mem_fd);
        restore_stdin();
        return 2;
    }

    void *fb_map = mmap(NULL, FB_SIZE_BYTES, PROT_READ | PROT_WRITE, MAP_SHARED,
                        g_mem_fd, (off_t)fb_phys);
    if (fb_map == MAP_FAILED) {
        perror("mmap framebuffer phys addr");
        munmap(axi_map, NS2_AXI_MAP_SIZE);
        close(g_mem_fd);
        restore_stdin();
        return 1;
    }
    g_hw_fb = (volatile uint16_t *)fb_map;

    fb_clear_transparent();
    memcpy((void *)g_hw_fb, g_shadow_fb, FB_SIZE_BYTES);

    scan_datasets();
    scan_saved_results();

    for (int i = 0; i < g_num_datasets; ++i) {
        if (strcmp(g_datasets[i].name, g_active_dataset) == 0) {
            g_selected_ds_idx = i;
            break;
        }
    }

    uint32_t init_ctrl = reg_rd(REG_CTRL);
    g_force_builtin = (init_ctrl & CTRL_EXT_EN) ? 0 : 1;

    reg_wr(REG_FB_BASE_ADDR, fb_phys);
    reg_wr(REG_CURSOR_POS, ((uint32_t)g_cur_y << 16) | (uint32_t)g_cur_x);
    push_fb_ctrl(1, 1, 0);

    g_mice_fd = open_usb_mouse_device(g_mouse_dev_path, sizeof(g_mouse_dev_path), &g_mouse_is_evdev);
    g_mouse_seen = (g_mice_fd >= 0) ? 1 : 0;

    printf("[OS] Lite-OS started on 1280x720 HDMI TX | FB=0x%08X | Mouse=%s (%s:%s)\n",
           fb_phys, g_mouse_seen ? "READY" : "waiting hotplug",
           g_mouse_is_evdev ? "evdev" : "ps2", g_mouse_dev_path);
    printf("[OS] Keys: [1/2/3/4]=Tabs [a]=BenchAll [p]=Pause [r]=Reset [s]=Sens [b]=Src [e]=Export [q]=Quit\n");

    telemetry_t tel;
    memset(&tel, 0, sizeof(tel));
    g_last_auto_save = time(NULL);

    while (g_running) {
        time_t now = time(NULL);
        read_telemetry(&tel);
        poll_usb_mouse(&tel, now);
        poll_keyboard(&tel);
        step_benchmark_suite(&tel);
        if (!g_bench_running)
            record_bench_entry(g_selected_ds_idx, &tel);

        if (now - g_last_auto_save >= 10) {
            g_last_auto_save = now;
            export_results(&tel, 0);
        }

        if (g_tab == TAB_LIVE)
            render_tab_live(&tel);
        else if (g_tab == TAB_RESULTS)
            render_tab_results(&tel);
        else if (g_tab == TAB_DATASETS)
            render_tab_datasets(&tel);
        else
            render_tab_bench(&tel);

        memcpy((void *)g_hw_fb, g_shadow_fb, FB_SIZE_BYTES);
        usleep(33000);
    }

    printf("\n[OS] Shutting down cleanly and disabling framebuffer overlay...\n");
    read_telemetry(&tel);
    export_results(&tel, 1);
    push_fb_ctrl(0, 0, 0);
    usleep(40000);

    if (g_mice_fd >= 0) close(g_mice_fd);
    munmap(fb_map, FB_SIZE_BYTES);
    munmap(axi_map, NS2_AXI_MAP_SIZE);
    close(g_mem_fd);
    restore_stdin();
    printf("[OS] Exited. Results saved in %s\n", g_results_dir);
    return 0;
}
