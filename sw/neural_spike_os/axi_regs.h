#ifndef AXI_REGS_H
#define AXI_REGS_H

#include <stdint.h>

#define NS2_AXI_BASE_PHYS   0x80000000UL
#define NS2_AXI_MAP_SIZE    0x10000UL

#define NS2_VERSION_OS      0x4E533202U
#define NS2_VERSION_LEGACY  0x4E533201U

#define REG_CTRL            0x0000U
#define REG_EXT_LEN         0x0004U
#define REG_RATE_DIV        0x0008U
#define REG_STATUS          0x0010U
#define REG_TOTAL_SPIKES    0x0014U
#define REG_COUNT_U1        0x0018U
#define REG_COUNT_U2        0x001CU
#define REG_COUNT_U3        0x0020U
#define REG_RATES_PACKED    0x0024U
#define REG_LATENCY_CYC     0x0028U
#define REG_VERSION_ID      0x002CU
#define REG_FB_BASE_ADDR    0x0030U
#define REG_FB_CTRL         0x0034U
#define REG_CURSOR_POS      0x0038U
#define REG_FB_STATUS       0x003CU
#define REG_CH0_SPIKES      0x0040U
#define REG_CH1_SPIKES      0x0044U
#define REG_CH2_SPIKES      0x0048U
#define REG_CH3_SPIKES      0x004CU

#define BRAM_BANK_A_OFF     0x4000U
#define BRAM_BANK_B_OFF     0x8000U
#define BRAM_MAX_FRAMES     4096U

#define CTRL_EXT_EN         (1U << 0)
#define CTRL_EXT_LOOP       (1U << 1)
#define CTRL_RST_PTR        (1U << 2)

#define FB_CTRL_ENABLE      (1U << 0)
#define FB_CTRL_CURSOR_EN   (1U << 1)
#define FB_CTRL_SOFT_PAUSE  (1U << 2)
#define FB_CTRL_SOFT_RESET  (1U << 3)
#define FB_CTRL_SENS_SHIFT  5
#define FB_CTRL_SENS_MASK   (3U << 5)
#define FB_CTRL_SENS_EN     (1U << 7)
#define FB_CTRL_BUILTIN     (1U << 8)

#define FB_STAT_ACTIVE      (1U << 0)
#define FB_STAT_FRAME_TOG   (1U << 1)
#define FB_STAT_UNDERRUN    (1U << 2)
#define FB_STAT_SOFT_PAUSE  (1U << 3)
#define FB_STAT_EXT_ACTIVE  (1U << 4)
#define FB_STAT_EFF_SENS(v) (((v) >> 5) & 0x3U)
#define FB_STAT_DIP_SW(v)   (((v) >> 8) & 0xFU)

#define FB_WIDTH            1280
#define FB_HEIGHT           720
#define FB_STRIDE_PX        1280
#define FB_SIZE_BYTES       (FB_WIDTH * FB_HEIGHT * 2U)

static inline uint16_t argb1555(int opaque, uint8_t r8, uint8_t g8, uint8_t b8)
{
    uint16_t a = opaque ? 0x8000U : 0x0000U;
    uint16_t r = ((uint16_t)(r8 >> 3) & 0x1FU) << 10;
    uint16_t g = ((uint16_t)(g8 >> 3) & 0x1FU) << 5;
    uint16_t b = ((uint16_t)(b8 >> 3) & 0x1FU);
    return (uint16_t)(a | r | g | b);
}

#define PX_TRANSPARENT      0x0000U
#define CLK_PROC_MHZ        148.5f

#endif
