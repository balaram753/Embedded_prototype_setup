# Experiment 01: Blinking a Single LED (Single Port)

Blinks a single onboard LED (currently **Blue** on `PF2` of **GPIO Port F**) on the **TI Tiva C TM4C123G LaunchPad** using direct register access. Change `LED_ACTIVE` in [main.c](main.c) to `LED_RED`, `LED_BLUE`, or `LED_GREEN` to switch colors.

![TI TM4C123GXL LaunchPad Blue LED Blinking](assets/led_blink_blue.jpg)

## Hardware Pin Mapping
| LED Color | LaunchPad Port & Pin | `GPIO_PORTF_DATA_R` Bit |
|-----------|----------------------|-------------------------|
| Red       | Port F, `PF1`        | `0x02` (`1 << 1`)       |
| Blue      | Port F, `PF2`        | `0x04` (`1 << 2`)       |
| Green     | Port F, `PF3`        | `0x08` (`1 << 3`)       |

## Option A: Windows PowerShell (GCC + OpenOCD — Tested & Working)
From `expriments/01_led_blink`:

1. Build `blink.elf`:
   ```powershell
   New-Item -ItemType Directory -Path build -Force | Out-Null
   arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=softfp -Os -Wall -Wextra -ffunction-sections -fdata-sections -T tm4c123gh6pm.ld -nostdlib "-Wl,--gc-sections" main.c startup_tm4c123g.c -o build/blink.elf
   ```
2. Flash & verify onto the connected TM4C123GXL LaunchPad:
   ```powershell
   openocd -f board/ti_ek-tm4c123gxl.cfg -c "program build/blink.elf verify reset exit"
   ```
   *(If the LED does not start blinking right after `Verified OK`, press the **RESET** button on the LaunchPad once.)*

## Option B: Keil uVision (Windows)
1. Open **Keil uVision** → **Project > New uVision Project...**
2. Select device **Texas Instruments > TM4C123x Series > TM4C123GH6PM** (requires **Keil MDK-ARM**, not C51).
3. In **Manage Run-Time Environment**, enable **CMSIS > CORE** and **Device > Startup**.
4. Add [main.c](main.c) to **Source Group 1**.
5. Open **Project > Options for Target > Debug**, select **Use: Stellaris ICDI**.
6. Build (**F7**) and Download (**F8** / **Flash > Download**), then press **RESET** on the board.

## Option C: GCC + `lm4flash` / OpenOCD (Linux)
```bash
make
make flash
# or with OpenOCD:
openocd -f board/ti_ek-tm4c123gxl.cfg -c "program build/blink.elf verify reset exit"
```
