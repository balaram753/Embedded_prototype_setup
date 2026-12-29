CC      = arm-none-eabi-gcc
OBJCOPY = arm-none-eabi-objcopy
SIZE    = arm-none-eabi-size

TARGET  = blink
BUILD   = build

CFLAGS  = -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=softfp \
          -Os -Wall -Wextra -ffunction-sections -fdata-sections
LDFLAGS = -T tm4c123gh6pm.ld -nostdlib -Wl,--gc-sections

SRCS    = main.c startup_tm4c123g.c

.PHONY: all flash clean

all: $(BUILD)/$(TARGET).bin

$(BUILD)/$(TARGET).elf: $(SRCS) tm4c123gh6pm.ld
	@mkdir -p $(BUILD)
	$(CC) $(CFLAGS) $(SRCS) $(LDFLAGS) -o $@
	$(SIZE) $@

$(BUILD)/$(TARGET).bin: $(BUILD)/$(TARGET).elf
	$(OBJCOPY) -O binary $< $@

flash: $(BUILD)/$(TARGET).bin
	lm4flash $<

clean:
	rm -rf $(BUILD)
