#!/usr/bin/env python3
import os
import sys
import math
import queue
import threading
import subprocess
import tkinter as tk
from tkinter import messagebox

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROM = os.path.join(ROOT, "build", "bytezilog_final_eeprom.bin")
EMU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "bytezilog_emulador")

COLORS = {
    30: "#000000", 31: "#e74c3c", 32: "#2ecc71", 33: "#f1c40f",
    34: "#3498db", 35: "#d66bdb", 36: "#40d9e6", 37: "#eeeeee",
    90: "#777777", 91: "#ff7777", 92: "#77ff77", 93: "#ffff77",
    94: "#7777ff", 95: "#ff77ff", 96: "#77ffff", 97: "#ffffff",
}
BG_COLORS = {40+i: c for i, c in enumerate([
    "#000000", "#e74c3c", "#2ecc71", "#f1c40f",
    "#3498db", "#d66bdb", "#40d9e6", "#eeeeee"
])}
BG_COLORS.update({100+i: c for i, c in enumerate([
    "#555555", "#ff7777", "#77ff77", "#ffff77",
    "#7777ff", "#ff77ff", "#77ffff", "#ffffff"
])})

WIDTH, HEIGHT = 80, 18
CELL_W, CELL_H = 12, 21
DEFAULT_FG, DEFAULT_BG = "#eeeeee", "#000000"
WALL_BLUE = "#168bd2"

class TerminalScreen:
    def __init__(self):
        self.cells = [[[" ", DEFAULT_FG, DEFAULT_BG] for _ in range(WIDTH)] for _ in range(HEIGHT)]
        self.row = 0
        self.col = 0
        self.fg = DEFAULT_FG
        self.bg = DEFAULT_BG
        self.bold = False
        self.esc = ""

    def clear(self):
        self.cells = [[[" ", DEFAULT_FG, DEFAULT_BG] for _ in range(WIDTH)] for _ in range(HEIGHT)]
        self.row = self.col = 0

    def put(self, ch):
        if ch == "\r":
            self.col = 0
        elif ch == "\n":
            self.row = min(HEIGHT - 1, self.row + 1)
        elif ch == "\b":
            self.col = max(0, self.col - 1)
        elif ch >= " ":
            if 0 <= self.row < HEIGHT and 0 <= self.col < WIDTH:
                self.cells[self.row][self.col] = [ch, self.fg, self.bg]
            self.col += 1
            if self.col >= WIDTH:
                self.col = 0
                self.row = min(HEIGHT - 1, self.row + 1)

    def csi(self, seq):
        if not seq:
            return
        final = seq[-1]
        raw = seq[:-1]
        if raw.startswith("?"):
            return
        parts = raw.split(";") if raw else ["0"]
        try:
            nums = [int(x) if x else 0 for x in parts]
        except ValueError:
            return
        if final == "H":
            r = nums[0] if len(nums) > 0 and nums[0] else 1
            c = nums[1] if len(nums) > 1 and nums[1] else 1
            self.row = max(0, min(HEIGHT-1, r-1))
            self.col = max(0, min(WIDTH-1, c-1))
        elif final == "J":
            if not nums or nums[0] in (0, 2):
                self.clear()
        elif final == "K":
            for x in range(max(0, self.col), WIDTH):
                self.cells[self.row][x] = [" ", DEFAULT_FG, DEFAULT_BG]
        elif final == "m":
            for n in nums:
                if n == 0:
                    self.fg, self.bg, self.bold = DEFAULT_FG, DEFAULT_BG, False
                elif n == 1:
                    self.bold = True
                elif n in COLORS:
                    self.fg = COLORS[n]
                elif n in BG_COLORS:
                    self.bg = BG_COLORS[n]

    def feed(self, data):
        for b in data:
            ch = chr(b)
            if self.esc:
                self.esc += ch
                if self.esc == "\x1b[":
                    continue
                if self.esc.startswith("\x1b[") and "@" <= ch <= "~":
                    self.csi(self.esc[2:])
                    self.esc = ""
                elif len(self.esc) > 40:
                    self.esc = ""
                continue
            if ch == "\x1b":
                self.esc = ch
            else:
                self.put(ch)

class ByteZilogWindow:
    def __init__(self, root):
        self.root = root
        self.root.title("ByteZilog — Pac-Man (Assembly Z80 original)")
        self.root.configure(bg="#080808")
        self.screen = TerminalScreen()
        self.events = queue.Queue()
        self.proc = None
        self.direction = "Right"
        self.mouth_open = True
        self.frame = 0

        header = tk.Label(
            root, text="BYTEZILOG  |  Z80 EMULADO  |  ASSEMBLY ORIGINAL",
            bg="#080808", fg="#40d9e6", font=("DejaVu Sans", 12, "bold")
        )
        header.pack(pady=(8, 4))

        self.canvas = tk.Canvas(
            root, width=WIDTH*CELL_W, height=HEIGHT*CELL_H,
            bg=DEFAULT_BG, highlightthickness=0
        )
        self.canvas.pack(padx=12, pady=8)

        footer = tk.Label(
            root, text="Mover: W A S D ou setas     Reiniciar: R     Sair: Q",
            bg="#080808", fg="#cccccc", font=("DejaVu Sans", 10)
        )
        footer.pack(pady=(2, 8))

        self.root.bind("<KeyPress>", self.keypress)
        self.root.protocol("WM_DELETE_WINDOW", self.close)
        self.start_emulator()
        self.draw()
        self.root.after(20, self.poll_output)
        self.animate()

    def start_emulator(self):
        if not os.path.isfile(ROM):
            messagebox.showerror("ByteZilog", f"Arquivo EEPROM não encontrado:\n{ROM}")
            self.root.destroy()
            return
        if not os.path.isfile(EMU):
            messagebox.showerror("ByteZilog", f"Emulador não compilado:\n{EMU}")
            self.root.destroy()
            return
        self.proc = subprocess.Popen(
            [EMU, ROM], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            stderr=None, bufsize=0
        )
        def reader():
            try:
                while True:
                    chunk = os.read(self.proc.stdout.fileno(), 4096)
                    if not chunk:
                        break
                    self.events.put(chunk)
            except OSError:
                pass
        threading.Thread(target=reader, daemon=True).start()

    def keypress(self, event):
        if not self.proc or self.proc.poll() is not None:
            return
        keys = {
            "Up": b"\x1b[A", "Down": b"\x1b[B",
            "Right": b"\x1b[C", "Left": b"\x1b[D",
        }
        data = keys.get(event.keysym)
        if event.keysym in ("Up", "Down", "Left", "Right"):
            self.direction = event.keysym
        elif event.char:
            letter = event.char.lower()
            if letter in ("w", "a", "s", "d"):
                self.direction = {"w": "Up", "a": "Left", "s": "Down", "d": "Right"}[letter]
            data = letter.encode("ascii", "ignore")
        if data:
            try:
                self.proc.stdin.write(data)
                self.proc.stdin.flush()
            except (BrokenPipeError, OSError):
                pass

    def poll_output(self):
        changed = False
        while True:
            try:
                self.screen.feed(self.events.get_nowait())
                changed = True
            except queue.Empty:
                break
        if changed:
            self.draw()
        if self.proc and self.proc.poll() is not None:
            self.root.after(100, self.close)
            return
        self.root.after(20, self.poll_output)

    def draw_wall(self, x0, y0, x1, y1):
        self.canvas.create_rectangle(
            x0+1, y0+1, x1-1, y1-1,
            fill=WALL_BLUE, outline="#42b9ff", width=1
        )

    def draw_pacman(self, cx, cy, radius):
        # Abertura da boca acompanha a última direção pressionada.
        if self.mouth_open:
            start = {"Right": 35, "Left": 215, "Up": 125, "Down": 305}.get(self.direction, 35)
            extent = 290
        else:
            start, extent = 5, 350
        self.canvas.create_arc(
            cx-radius, cy-radius, cx+radius, cy+radius,
            start=start, extent=extent, style=tk.PIESLICE,
            fill="#ffe600", outline="#ffe600"
        )
        self.canvas.create_oval(
            cx+radius*0.12, cy-radius*0.48,
            cx+radius*0.36, cy-radius*0.20,
            fill="#111111", outline="#111111"
        )

    def draw_ghost(self, cx, cy, radius, color):
        # Corpo arredondado e base ondulada, no estilo arcade.
        x0, y0 = cx-radius, cy-radius
        x1, y1 = cx+radius, cy+radius
        self.canvas.create_oval(x0, y0, x1, cy+radius*0.55,
                                fill=color, outline=color)
        self.canvas.create_rectangle(x0, cy, x1, y1-radius*0.05,
                                     fill=color, outline=color)
        steps = 4
        step = (x1-x0)/steps
        for i in range(steps):
            bx = x0+i*step
            self.canvas.create_polygon(
                bx, y1-radius*0.15,
                bx+step*0.5, y1-radius*0.48,
                bx+step, y1-radius*0.15,
                fill=color, outline=color
            )
        eye_y = cy-radius*0.05
        for ex in (cx-radius*0.38, cx+radius*0.12):
            self.canvas.create_oval(ex, eye_y-radius*0.25, ex+radius*0.34,
                                    eye_y+radius*0.25, fill="white", outline="white")
            self.canvas.create_oval(ex+radius*0.13, eye_y-radius*0.10,
                                    ex+radius*0.25, eye_y+radius*0.12,
                                    fill="#153b9a", outline="#153b9a")

    def draw(self):
        self.canvas.delete("all")

        # Detecta as linhas do tabuleiro: nelas há várias bolinhas ou blocos azuis.
        # Assim, C e M do HUD/legendas continuam sendo letras normais.
        maze_rows = set()
        for y, row in enumerate(self.screen.cells):
            dots = sum(1 for ch, fg, bg in row if ch in (".", "*"))
            blue_blocks = sum(1 for ch, fg, bg in row if bg != DEFAULT_BG)
            if dots >= 3 or blue_blocks >= 3:
                maze_rows.add(y)

        for y, row in enumerate(self.screen.cells):
            for x, cell in enumerate(row):
                ch, fg, bg = cell
                x0, y0 = x*CELL_W, y*CELL_H
                x1, y1 = x0+CELL_W, y0+CELL_H
                cx, cy = x0+CELL_W/2, y0+CELL_H/2
                in_maze = y in maze_rows

                if bg != DEFAULT_BG:
                    self.draw_wall(x0, y0, x1, y1)

                if ch == "." and in_maze:
                    self.canvas.create_oval(cx-1.7, cy-1.7, cx+1.7, cy+1.7,
                                            fill="#fff4cf", outline="")
                elif ch == "*" and in_maze:
                    pulse = 1.0 + (0.18 if self.frame % 2 else 0)
                    r = 4.0*pulse
                    self.canvas.create_oval(cx-r, cy-r, cx+r, cy+r,
                                            fill="#ffffff", outline="#fff4a8", width=1)
                elif ch == "C" and in_maze:
                    self.draw_pacman(cx, cy, min(CELL_W, CELL_H)*0.46)
                elif ch == "M" and in_maze:
                    ghost_color = fg if fg not in (DEFAULT_FG, "#eeeeee") else "#ff3030"
                    self.draw_ghost(cx, cy, min(CELL_W, CELL_H)*0.46, ghost_color)
                elif ch != " ":
                    self.canvas.create_text(
                        cx, cy, text=ch, fill=fg,
                        font=("DejaVu Sans Mono", 11, "bold" if self.screen.bold else "normal")
                    )

    def animate(self):
        self.frame += 1
        self.mouth_open = not self.mouth_open
        self.draw()
        self.root.after(180, self.animate)

    def close(self):
        if self.proc and self.proc.poll() is None:
            try:
                self.proc.stdin.write(b"q")
                self.proc.stdin.flush()
            except Exception:
                pass
            self.proc.terminate()
            try:
                self.proc.wait(timeout=1)
            except subprocess.TimeoutExpired:
                self.proc.kill()
        self.root.destroy()

def main():
    if not os.path.exists(ROM):
        print(f"ERRO: não encontrei {ROM}", file=sys.stderr)
        sys.exit(1)
    root = tk.Tk()
    ByteZilogWindow(root)
    root.mainloop()

if __name__ == "__main__":
    main()
