# Thai Terminal Kit (Geist Mono + Anuphan Terminal)

ชุดฟอนต์และคอนฟิกสำหรับ **Windows Terminal + PowerShell + CLI/TUI** (เช่น `agy`, Claude Code, Go/Bubble Tea TUI) ให้แสดงผลและพิมพ์ **ภาษาไทยผสมอังกฤษ** ได้สวยคมสไตล์ **macOS** เคอร์เซอร์ตรงตำแหน่ง สระ/วรรณยุกต์ไม่ซ้อน ไม่ขาดบน-ล่าง และสระ `ำ` ไม่ทำให้เคอร์เซอร์เพี้ยน

## แก้ปัญหาอะไรบ้าง?
- **ฟอนต์สไตล์ macOS ที่ลงตัวทั้งไทย-อังกฤษ:** จับคู่ **`Geist Mono`** (ทรงมินิมอลใกล้เคียง Apple SF Mono) กับ **`Anuphan Terminal`** (ดัดแปลงจากฟอนต์ *Anuphan* ให้เป็น Monospace `600` หน่วยเท่า `Geist Mono` เป๊ะ)
- **แก้ `ญี่ปุ่น / ปฏิรูป / กตัญญู` ซ้อนติดกัน:** บีบเฉพาะอักษรไทยตัวกว้างพิเศษ (`ญ ณ ฒ ฌ พ ฟ ฬ`) ให้พอดีช่อง `600` หน่วย พร้อมขยับจุดยึดสระ/วรรณยุกต์ (`GPOS` anchors) ตามครบทุกตัว
- **แก้ `เพ / ไป / อะไร / งะงำ` ห่างผิดปกติ:** ปรับตำแหน่งสระหน้า (`เ โ ใ ไ`) และสระหลัง (`ะ า ๅ`) ให้สมดุลในช่อง Monospace
- **แก้ `ำ` (`กำ ทำ จำกัด น้ำ`) ทำให้เคอร์เซอร์เบี้ยว:** ใช้โหมด `"compatibility.textMeasurement": "wcswidth"` ให้ Windows Terminal นับ `พยัญชนะ + ำ` = 2 ช่องตรงกับ TUI/CLI ควบคู่กับการจูน glyph `ำ` ในฟอนต์ให้วงกลม `ํ` เกาะบนไหล่พยัญชนะตัวหน้าพอดี
- **แก้สระบน-ล่างโดนตัด + Encoding พัง:** ตั้ง `"cellHeight": "1.45"`, `"padding": "8, 10, 8, 10"` และบังคับ UTF-8 (`chcp 65001` + ค่าเริ่มต้น UTF-8 สำหรับ `Out-File`/`Set-Content`) ใน PowerShell `$PROFILE` อัตโนมัติ
- **พร้อมทำงานกับ Agent / Git / Python / Pager:** ตั้ง `git core.quotepath=false` (แสดงชื่อไฟล์ภาษาไทยตรงๆ ไม่เป็น `\340\270...`), `i18n.*Encoding=utf-8`, และ User Env (`PYTHONUTF8=1`, `LESSCHARSET=utf-8`, `EDITOR=code --wait`) สำหรับทุก subprocess

---

## ติดตั้งแบบ 1 คลิก (ไม่ต้องใช้สิทธิ์ Admin)

เปิด **PowerShell** ใน Windows Terminal แล้วรันคำสั่งนี้:

```powershell
irm https://raw.githubusercontent.com/natha-i96/thai-terminal-kit/main/install.ps1 | iex
```

หรือถ้าโหลด/clone โฟลเดอร์นี้ไว้ในเครื่อง:

```powershell
git clone https://github.com/natha-i96/thai-terminal-kit.git
cd thai-terminal-kit
.\install.ps1
```

จากนั้น **ปิดแล้วเปิด Windows Terminal ใหม่ 1 รอบ** เพื่อโหลดฟอนต์และค่าตั้งต้นใหม่ครับ

> **หมายเหตุ:** หาก PowerShell เตือนเรื่อง ExecutionPolicy ตอนเปิดหน้าต่างใหม่ ให้รันครั้งเดียว:
> ```powershell
> Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
> ```

### ตัวเลือกเพิ่มเติมของ `install.ps1`
```powershell
.\install.ps1 -FontSize 13 -CellHeight "1.5"       # ปรับขนาดฟอนต์ / ระยะบรรทัด
.\install.ps1 -SkipTerminalConfig                  # ลงแค่ฟอนต์ + PowerShell UTF-8
.\install.ps1 -SkipPowerShellProfile               # ลงแค่ฟอนต์ + Windows Terminal + Git/Env
.\install.ps1 -SkipEnvAndGit                       # ไม่แก้ git global config และ User Env
```

---

## ชุดข้อความสำหรับทดสอบหลังติดตั้ง
```text
เกม เวลา เพ ไป ไม่เป็น ตัวเกม สเปค | กำ ทำ จำกัด คำสั่ง ทำงาน น้ำ น่ำ กำลังดำเนินการ
อะไร งะงำ จะทำ กระทำ นะคะ สะอาด สาขา ภาษาไทย | ญี่ปุ่น ปฏิรูป กตัญญู ขี้เกียจ (100% UTF-8!)
```

---

## สร้างฟอนต์เองจากต้นฉบับ (Reproducible Build)
หากอยากปรับจูนระยะตัวอักษรเอง สามารถรันสคริปต์ใน `scripts/build_anuphan_terminal.py` ได้เลย:
```bash
pip install fonttools
python scripts/build_anuphan_terminal.py --input Anuphan[wght].ttf --output fonts/AnuphanTerminal
```

## License & Credits
ฟอนต์ทั้งหมดในโปรเจกต์นี้เผยแพร่ภายใต้สัญญาอนุญาต **SIL Open Font License 1.1 (OFL-1.1)** (แชร์และใช้งานฟรีทั้งส่วนตัวและเชิงพาณิชย์):
- **Anuphan Terminal** ดัดแปลงจาก [Anuphan](https://github.com/cadsondemak/Anuphan) — Copyright 2019 The Anuphan Project Authors (ดู `fonts/AnuphanTerminal/OFL.txt`)
- **Geist Mono** โดย [Vercel](https://github.com/vercel/geist-font) — Copyright 2023-2025 Vercel, Inc. (ดู `fonts/GeistMono/OFL.txt`)
