# Embedded Prototype Setup — TI Tiva C TM4C123G LaunchPad

Texas Instruments’ TM4C12x MCUs offer the industry’s popular ARM® Cortex®-M4F core with scalable memory and package options, a wide array of wired connectivity peripherals, advanced application functions, high performance analog integration, and extensive software solutions. In addition, Texas Instruments offers a complete solution to get to market quickly, with evaluation and development boards, white papers, application notes, an easy-to-use peripheral driver library, and a strong support, sales, and distributor network.

This repository supports setting up a development environment and programming the Texas Instruments Tiva C Series [TM4C123GH6PMI](https://www.ti.com/tool/EK-TM4C123GXL) LaunchPad microcontroller on **Windows** (Keil uVision IDE) and **Linux** (ARM GCC + `lm4flash` / OpenOCD).

Included in this repository / workspace:

- `keil5.EXE` — Keil MDK-ARM uVision 5 installer (if present locally; run automatically by `setup.ps1` when Keil is not yet installed).
- `MDK_Stellaris_ICDI_AddOn.exe` — Official Keil MDK add-on restoring Stellaris ICDI debug adapter support for Keil MDK v5.29+.
- `spmc016a.zip` — Official TI Stellaris ICDI USB drivers (`boot_usb.inf`, `stellaris_icdi_com.inf`, `stellaris_icdi_debug.inf`).
- `TivaWare_C_Series-2.2.0.295.zip` — TI TivaWare™ C Series Peripheral Driver Library and examples (extracted automatically to `C:\ti\TivaWare_C_Series-2.2.0.295` on Windows and `/opt/ti/TivaWare_C_Series-2.2.0.295` on Linux).
- `setup.ps1` — Automated PowerShell setup script for Windows 10 / 11 (Keil 5, Stellaris ICDI drivers & add-on, TivaWare SDK, and QEMU).
- `setup.sh` — Automated shell setup script for Linux (ARM GCC, `openocd`, `lm4flash`, `qemu-system-arm`, TivaWare SDK, and `udev` rules).

Adapted from:

- [lairdrt/tm4c123g-keil](https://github.com/lairdrt/tm4c123g-keil)
- [Introduction to TM4C123 Tiva C Series LaunchPad](https://microcontrollerslab.com/introduction-tiva-tm4c123g-launchpad/)
- [Getting started with Keil uVision: Write your first Program for Tiva LaunchPad](https://microcontrollerslab.com/keil-uvision-first-program/)

---

## Quick Automated Setup

### Windows (PowerShell)

1. Clone this repository:

   ```powershell
   git clone https://github.com/balaram753/Embedded_prototype_setup.git
   cd Embedded_prototype_setup
   ```

2. Open **PowerShell as Administrator** and run:

   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\setup.ps1
   ```

   Options:
   - `-DriversOnly` — Extract `spmc016a.zip` and install Stellaris ICDI USB drivers only.
   - `-KeilPath "D:\Keil_v5"` — Specify a custom Keil installation directory (default: `C:\Keil_v5`).
   - `-SkipKeilCheck` — Skip checking for an existing Keil uVision installation.

### Linux (All Distributions)

1. Clone this repository:

   ```bash
   git clone https://github.com/balaram753/Embedded_prototype_setup.git
   cd Embedded_prototype_setup
   ```

2. Make the script executable and run it:

   ```bash
   chmod +x setup.sh
   ./setup.sh
   ```

   The script automatically detects your package manager (`apt`, `dnf`, `yum`, `pacman`, `zypper`, `apk`, `xbps-install`, `emerge`), installs the `arm-none-eabi` GCC toolchain, `openocd`, `lm4flash` (building from `lm4tools` if not packaged), and configures `udev` rules for the Stellaris ICDI (`1cbe:00fd`).

---

## Manual Setup (Windows — Keil uVision IDE)

### 1. Versions Tested

- Microsoft Windows 10 / 11 (64-bit)
- Keil uVision V5.38+
- Texas Instruments Interface DLL (`lmidk-agdi.dll`)
- Stellaris USB ICDI DFU Device & Stellaris ICDI JTAG/SWD Interface (`spmc016a.zip`)

### 2. Install Keil uVision IDE

The [Keil uVision IDE](https://developer.arm.com/documentation/101407/0538/About-uVision) is part of the [Keil Microcontroller Development Kit (MDK)](https://developer.arm.com/Tools%20and%20Software/Keil%20MDK). Registration is free; enter `TM4C123G` as the device when registering.

1. [Register to download MDK-ARM](https://www.keil.com/demo/eval/armv4.htm).
2. Download and run **MDKxxx.exe**.
3. Follow the installer prompts (accept the default `C:\Keil_v5` directory).
4. After installation, **Keil Pack Installer** launches automatically.

### 3. Customize Keil Installation with the Pack Installer

1. Wait for the Pack Installer to finish populating the device list.
2. Search for **TM4C123GH6PM**.
3. Verify the **Keil::TM4C_DFP** (Device Family Pack) and **ARM::CMSIS** packages show **Up to date** (click **Install** / **Update** if not).
4. Close the Pack Installer.

### 4. Install MDK Stellaris ICDI Debug Adapter Fix
>
> In MDK v5.29 and newer, native support for the Stellaris ICDI debug adapter was removed, which causes a debugger DLL error (`lmidk-agdi.dll` missing).

Reference: [UVISION: Stellaris ICDI Debug Adapter Support](https://developer.arm.com/documentation/ka002280/latest)

1. Run **`MDK_Stellaris_ICDI_AddOn.exe`** included in this repository (or run `.\setup.ps1`).
2. Follow the installation instructions and accept the default Keil directory (`C:\Keil_v5`).

### 5. Install Windows USB Drivers

The LaunchPad does not install drivers automatically via Windows Plug-and-Play.

**Automated:** Run `.\setup.ps1` as Administrator (it extracts `spmc016a.zip` and installs all `.inf` files via `pnputil`).

**Manual:**

1. Extract `spmc016a.zip` (downloaded from [TI Stellaris ICDI Drivers](https://www.ti.com/tool/STELLARIS_ICDI_DRIVERS)) to a local folder.
2. Plug the LaunchPad into a USB port (ensure **PWR SELECT** is set to **DEBUG**).
3. Open **Device Manager** and look under **Other devices** for the two Stellaris devices.
4. Right-click each device → **Update driver** → **Browse my computer for drivers** → select the extracted `stellaris_icdi_drivers` folder with **Include subfolders** checked.
5. Confirm both **Stellaris ICDI JTAG/SWD Interface** and **Stellaris Virtual Serial Port** appear without warning icons.

---

## Programming the Device

### Connect the LaunchPad Board

1. Set the **PWR SELECT** switch on the board to **DEBUG**.
2. Connect the USB cable to the **DEBUG** micro-USB port (top of the board).
3. Confirm the green **PWR** LED illuminates.

### Using Keil uVision (Windows)

1. Launch **Keil uVision**.
2. Open your project via **Project > Open Project...** (`*.uvprojx`).
3. Open **Project > Options for Target... > Debug** tab:
   - Select the **Use:** radio button on the right.
   - Choose **Stellaris ICDI** from the dropdown and click **OK**.
4. Clean and build:
   - **Project > Clean Targets**
   - **Project > Build Target**
5. Flash to the board:
   - **Flash > Download**
6. Press the **RESET** button on the LaunchPad to run the firmware.

### Using GCC + OpenOCD (Windows PowerShell — Tested & Working)
`setup.ps1` installs `arm-none-eabi-gcc` and `openocd` (`xpack-openocd-0.12.0-4`). From an experiment folder (e.g. `expriments/01_led_blink`):
```powershell
New-Item -ItemType Directory -Path build -Force | Out-Null
arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=softfp -Os -Wall -Wextra -ffunction-sections -fdata-sections -T tm4c123gh6pm.ld -nostdlib "-Wl,--gc-sections" main.c startup_tm4c123g.c -o build/blink.elf
openocd -f board/ti_ek-tm4c123gxl.cfg -c "program build/blink.elf verify reset exit"
```

### Using GCC + lm4flash / OpenOCD (Linux)

- Flash a `.bin` image with `lm4flash`:

  ```bash
  lm4flash build/firmware.bin
  ```

- Or debug with OpenOCD:

  ```bash
  openocd -f board/ti_ek-tm4c123gxl.cfg
  ```

### Simulating with QEMU (Windows & Linux, No Hardware Needed)

Both `setup.ps1` and `setup.sh` install `qemu-system-arm` in one step. You can test Stellaris/Cortex-M firmware without a physical board:

```bash
qemu-system-arm -M lm3s6965evb -nographic -kernel build/firmware.elf
```

### Hardware Demo (Experiment 01 — Single LED Blink)

Verified on the **EK-TM4C123GXL** LaunchPad (`PWR SELECT = DEBUG`, USB connected to `DEBUG` port):

![TI TM4C123GXL LaunchPad Blue LED Blinking](expriments/01_led_blink/assets/led_blink_blue.jpg)

---

## Troubleshooting

- **Keil debugger DLL error (`lmidk-agdi.dll`):** Re-run `MDK_Stellaris_ICDI_AddOn.exe` and ensure it installs into the same folder as `Keil_v5`.
- **Windows driver signature or detection issue:** Verify the USB cable is plugged into the **DEBUG** port (not **DEVICE**) and **PWR SELECT** is set to **DEBUG**.
- **Linux permission denied on `/dev/ttyACM0` or USB:** Re-plug the board after running `setup.sh`, and log out/in if you were newly added to the `dialout` / `uucp` / `plugdev` group.

---

## Contact & Issues

For setup issues, questions, or feedback:

- **GitHub Issues:** [balaram753/Embedded_prototype_setup/issues](https://github.com/balaram753/Embedded_prototype_setup/issues)
- **Portfolio:** [https://balaram.me](https://balaram.me)
- **LinkedIn:** [https://linkedin.com/in/chbalaram](https://linkedin.com/in/chbalaram)

---

## Trademarks

LaunchPad, BoosterPack, and TivaWare are trademarks of Texas Instruments.  
ARM and Cortex are registered trademarks of ARM Limited.  
microSD is a registered trademark of SD-3C, LLC.  
OLED is a registered trademark of LG Electronics Inc. Corporation.  
All other trademarks are the property of their respective owners.
