# Thai Terminal Kit v2.0 (Geist Mono + Anuphan Terminal)

ชุดฟอนต์และคอนฟิกสำหรับ **Windows Terminal, VS Code / Cursor, PowerShell, macOS / Linux / WSL** และ **AI Coding Agent CLI** (`agy`, Claude Code, Codex CLI, Gemini CLI, OpenCode) ให้แสดงผลและพิมพ์ **ภาษาไทยผสมอังกฤษ** ได้สวยคมสไตล์ **macOS** เคอร์เซอร์ตรงตำแหน่ง สระ/วรรณยุกต์ไม่ซ้อน ไม่ขาดบน-ล่าง และสระ `ำ` ไม่ทำให้เคอร์เซอร์เพี้ยน

## แก้ปัญหาอะไรบ้าง?
- **ฟอนต์สไตล์ macOS ที่ลงตัวทั้งไทย-อังกฤษ:** จับคู่ **`Geist Mono`** (ทรงมินิมอลใกล้เคียง Apple SF Mono) กับ **`Anuphan Terminal`** (ดัดแปลงจากฟอนต์ *Anuphan* ให้เป็น Monospace `600` หน่วยเท่า `Geist Mono` เป๊ะ)
- **แก้ `ญี่ปุ่น / ปฏิรูป / กตัญญู / คุณ` ซ้อนหรือบีบ:** ปรับอักษรไทยตัวกว้างพิเศษ (`ญ ณ ฒ ฌ` ที่ `548/600` ความสูง `0.88x` และ `พ ฟ ฬ` ที่ `535/600`) พร้อมขยับจุดยึดสระ/วรรณยุกต์ (`GPOS` anchors) ตามครบทุกตัว
- **แก้ `เพ / ไป / รักษา / อะไร / งะงำ` ห่างผิดปกติ:** จัดสมดุลสระหน้า (`เ โ ใ ไ`) และสระหลัง (`ะ า ๅ`) ตามรอยต่อพยางค์ภาษาไทย
- **แก้ `ำ` (`กำ ทำ จำกัด น้ำ`) ทำให้เคอร์เซอร์เบี้ยว:** ใช้โหมด `"compatibility.textMeasurement": "wcswidth"` บน Windows Terminal ควบคู่กับการจูน glyph `ำ` ในฟอนต์ให้วงกลม `ํ` เกาะบนไหล่พยัญชนะตัวหน้าพอดีและนับ 2 ช่องตรงกับ CLI/TUI
- **แก้สระบน-ล่างโดนตัด + Encoding พังทุกระดับ:** ตั้ง `"cellHeight": "1.45"`, PowerShell UTF-8 (`chcp 65001` + `Out-File`/`Set-Content` UTF-8), Git UTF-8 (`core.quotepath=false`), และ User Env (`PYTHONUTF8=1`, `LESSCHARSET=utf-8`, `LANG=en_US.UTF-8`, `EDITOR=code --wait`)
- **รองรับ VS Code / Cursor & macOS / Linux / WSL (ใหม่ใน v2.0):** ตั้งค่า Integrated Terminal ให้ VS Code / Cursor อัตโนมัติ, มี **`doctor.ps1`** ตรวจสุขภาพภาษาไทยครบทุกชั้น, และมี **`install.sh`** + Zsh Thai Backspace Widget สำหรับ macOS/Linux/WSL

---

## ติดตั้งแบบ 1 คลิก (ไม่ต้องใช้สิทธิ์ Admin)

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/natha-i96/thai-terminal-kit/main/install.ps1 | iex
```

**ตรวจสุขภาพภาษาไทยบนเครื่อง (Doctor):**
```powershell
irm https://raw.githubusercontent.com/natha-i96/thai-terminal-kit/main/doctor.ps1 | iex
```

**ตัวเลือกเพิ่มเติมของ `install.ps1` (เมื่อ clone ลงเครื่อง):**
```powershell
.\install.ps1 -FontSize 13 -CellHeight "1.5"       # ปรับขนาดฟอนต์ / ระยะบรรทัด
.\install.ps1 -FixVSCodeGpu                        # ปิด GPU renderer ใน VS Code/Cursor ถ้าสระซ้อนหรือเป็นกล่อง
.\install.ps1 -SkipTerminalConfig                  # ข้ามการแก้ Windows Terminal settings.json
.\install.ps1 -SkipPowerShellProfile               # ข้ามการแก้ PowerShell $PROFILE
.\install.ps1 -SkipEnvAndGit                       # ข้ามการแก้ git global config และ User Env
.\install.ps1 -SkipIdeConfig                       # ข้ามการแก้ VS Code / Cursor settings.json
```

> **หมายเหตุ:** หาก PowerShell เตือนเรื่อง ExecutionPolicy ตอนเปิดหน้าต่างใหม่ ให้รันครั้งเดียว:
> ```powershell
> Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
> ```

### macOS / Linux / WSL
```bash
curl -fsSL https://raw.githubusercontent.com/natha-i96/thai-terminal-kit/main/install.sh | bash
```
- ลงฟอนต์ `Geist Mono` + `Anuphan Terminal` แบบ per-user (`~/Library/Fonts` หรือ `~/.local/share/fonts`)
- ตั้ง `git` UTF-8 + เพิ่ม **Zsh Thai Backspace Widget** ใน `~/.zshrc` (แก้ Backspace ลบหายทั้งพยางค์ใน Zsh ให้ลบทีละสระ/วรรณยุกต์แทน)
- ตั้งฟอนต์ใน Terminal ที่ใช้:
  - **VS Code / Cursor:** `"terminal.integrated.fontFamily": "'Geist Mono', 'Anuphan Terminal'"`, `"terminal.integrated.lineHeight": 1.45`
  - **WezTerm:** `config.font = wezterm.font_with_fallback({ 'Geist Mono', 'Anuphan Terminal' })`
  - **iTerm2:** `Font = Geist Mono`, `Non-ASCII Font = Anuphan Terminal`
  - **Ghostty:** `font-family = "Geist Mono"` และ `font-family = "Anuphan Terminal"`

---

## ตารางปัญหาที่ทราบของ AI Agent CLI & วิธีเลี่ยง (Known Upstream Issues)

ปัญหาบางส่วนเกิดจาก **ตัว TUI/CLI เอง** ไม่ได้เกิดจากฟอนต์หรือ Terminal ตารางนี้สรุปวิธีรับมือจาก GitHub Issues จริง:

| เครื่องมือ | ปัญหาภาษาไทยที่พบบ่อย | วิธีแก้ / ทางเลี่ยง |
| :--- | :--- | :--- |
| **`agy` CLI** | พิมพ์/แก้พรอมต์ไทยยาวๆ กลางประโยคไม่ถนัด | กด **`Ctrl+G`** เพื่อเปิดพิมพ์ใน VS Code (`EDITOR=code --wait`) เซฟปิดแท็บแล้วข้อความจะส่งกลับเข้าช่องพิมพ์ทันที |
| **Claude Code** | 1) Backspace ลบหายทั้งพยางค์ (`#83449`, `#85552`)<br>2) บางเวอร์ชันบน Windows กินตัวอักษรหายตั้งแต่ PTY bytes (`#87856`)<br>3) VS Code Terminal สระซ้อน/เป็นกล่อง (`#19640`) | 1) กด `Ctrl+G` แก้ใน Editor หรือใช้ Claude Desktop App<br>2) รัน `.\install.ps1 -FixVSCodeGpu` (หรือ `/terminal-setup` ใน Claude Code) |
| **OpenAI Codex CLI** | Backspace เคยลบทั้งพยางค์บน Windows (`#30657`) | อัปเดต Codex CLI เป็นเวอร์ชันล่าสุด (แก้แล้วใน PR `#38662`) |
| **Gemini CLI (npm)** | สระลอยเฉพาะโหมด interactive STDIN บน Windows (`#13220`) | ใช้ Argument Mode (`gemini "คำสั่งภาษาไทย"`) หรืออัปเดต CLI รุ่นล่าสุด |
| **PowerShell 5.1** | `PSReadLine 2.0.0` เก่า วาง/ลบไทยใน shell เพี้ยน | แนะนำลง PowerShell 7: `winget install Microsoft.PowerShell` |

---

## ชุดข้อความสำหรับทดสอบหลังติดตั้ง
```text
เกม เวลา เพ ไป ไม่เป็น ตัวเกม สเปค | กำ ทำ จำกัด คำสั่ง ทำงาน น้ำ น่ำ กำลังดำเนินการ
อะไร งะงำ จะทำ กระทำ นะคะ สะอาด สาขา ภาษาไทย | ญี่ปุ่น ปฏิรูป กตัญญู รักษา ไก่ คุณ ณณ (100% UTF-8!)
```

---

## สร้างฟอนต์เองจากต้นฉบับ (Reproducible Build)
```bash
pip install fonttools
python scripts/build_anuphan_terminal.py --input Anuphan[wght].ttf --output fonts/AnuphanTerminal
```

## License & Credits
ฟอนต์ทั้งหมดในโปรเจกต์นี้เผยแพร่ภายใต้สัญญาอนุญาต **SIL Open Font License 1.1 (OFL-1.1)** (แชร์และใช้งานฟรีทั้งส่วนตัวและเชิงพาณิชย์):
- **Anuphan Terminal** ดัดแปลงจาก [Anuphan](https://github.com/cadsondemak/Anuphan) — Copyright 2019 The Anuphan Project Authors (`fonts/AnuphanTerminal/OFL.txt`)
- **Geist Mono** โดย [Vercel](https://github.com/vercel/geist-font) — Copyright 2023-2025 Vercel, Inc. (`fonts/GeistMono/OFL.txt`)
