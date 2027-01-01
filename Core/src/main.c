#include "ti_msp_dl_config.h"
#include "core_portme.h"

extern int coremark_main(void);

int main(void)
{
    SYSCFG_DL_init();
    DL_CORE_configInstruction(DL_CORE_CACHE_ENABLED,
        DL_CORE_PREFETCH_ENABLED, DL_CORE_LITERAL_CACHE_ENABLED);

#if defined(COREMARK_SRAM)
    ee_printf("\r\nCoreMark start: MSPM0L1306 @ %lu Hz (hot list/CRC functions in SRAM, rest in flash)\r\n",
        (unsigned long)CPUCLK_FREQ);
#elif defined(COREMARK_FS)
    ee_printf("\r\nCoreMark start: MSPM0L1306 @ %lu Hz (flash execution, cache on, function_sections)\r\n",
        (unsigned long)CPUCLK_FREQ);
#else
    ee_printf("\r\nCoreMark start: MSPM0L1306 @ %lu Hz (flash execution, cache on)\r\n",
        (unsigned long)CPUCLK_FREQ);
#endif
    ee_printf("Clock: SYSOSC_FREQ=%u CLK_STATUS=0x%lx FLASH_CTL=0x%lx\r\n",
        (unsigned)DL_SYSCTL_getCurrentSYSOSCFreq(),
        (unsigned long)DL_SYSCTL_getClockStatus(),
        (unsigned long)DL_CORE_getInstructionConfig());

    /* MSPM0L130x has no SYSPLL and a single 32 MHz SYSOSC base frequency:
       MCLK must run directly from SYSOSC at its base (32 MHz) setting. */
    if (DL_SYSCTL_getCurrentSYSOSCFreq() != DL_SYSCTL_SYSOSC_FREQ_BASE)
    {
        ee_printf("WARNING: SYSOSC is not in the expected 32 MHz state\r\n");
    }

    (void)coremark_main();
    ee_printf("CoreMark finished.\r\n");

    while (1)
    {
    }
    
}
