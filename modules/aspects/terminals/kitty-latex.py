"""Kitten: renderiza as fórmulas LaTeX visíveis na janela num painel flutuante.

Instalado pelo home-manager em ~/.config/kitty/latex_view.py (ver kitty.nix).
O mesmo arquivo tem dois papéis:
  - como kitten (dentro do kitty): captura a tela e abre o painel;
  - como script (kitty +launch, dentro do painel): renderiza e mostra.
"""
import hashlib
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

TEXBIN = '@texbin@'  # substituído pelo Nix (replaceVars)
# Python não precisa de checagem: tudo roda no Python embutido do kitty.
CACHE = Path(os.environ.get('XDG_CACHE_HOME') or Path.home() / '.cache') / 'kitty-latex'
# Corpo multilinha sem linha em branco: o TeX não aceita parágrafo dentro de
# matemática, e isso impede parear um $$ solto com o de um bloco mais abaixo.
BODY = r'(?:(?!\n[ \t]*\n).)+?'
PATTERN = re.compile(
    rf'\$\$(?P<a>{BODY})\$\$|\\\[(?P<b>{BODY})\\\]|\\\((?P<c>{BODY})\\\)'
    rf'|(?P<env>\\begin\{{(?P<n>(?:equation|align|gather|multline)\*?)\}}{BODY}\\end\{{(?P=n)\}})'
    # $...$ numa linha, sem espaço colado nos $ (evita "custa $5 e $10")
    r'|(?<![\\$\w])\$(?P<d>[^\s$](?:[^$\n]*?[^\s$\\])?)\$(?![\w$])',
    re.S,
)


# ---- kitten (roda dentro do processo do kitty) ----

def main(args: list[str]) -> None:
    pass


def handle_result(args: list[str], answer: str, target_window_id: int, boss) -> None:
    from kitty.constants import kitten_exe, kitty_exe
    from kitty.fast_data_types import get_options

    w = boss.window_id_map.get(target_window_id)
    if w is None:
        return
    fd, path = tempfile.mkstemp(prefix='kitty-latex-', suffix='.txt')
    with os.fdopen(fd, 'w') as f:
        # Só a tela visível; marcadores de quebra (\r) mantêm uma linha por fileira
        # de células, necessário para achar colunas de borda de multiplexadores.
        f.write(w.as_text(add_wrap_markers=True))
    c = get_options().foreground
    # Janela normal (não layer-shell) para o WM poder mover; no niri uma
    # window-rule com app-id "kitty-latex" a deixa flutuante.
    subprocess.Popen(
        [kitty_exe(), '--class=kitty-latex', '--title=LaTeX',
         '-o', 'background_opacity=1', '-o', 'remember_window_size=no',
         '-o', 'initial_window_width=100c', '-o', 'initial_window_height=30c',
         kitty_exe(), '+launch', main.__code__.co_filename, path, f'{c.red:02x}{c.green:02x}{c.blue:02x}'],
        start_new_session=True, stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )


handle_result.no_ui = True  # equivale a @result_handler(no_ui=True)


# ---- viewer (roda dentro do painel) ----

def find_tool(name: str) -> str | None:
    """Binário do TeX Live do Nix; fora do Nix, procura no PATH."""
    import shutil
    p = Path(TEXBIN, name)
    return str(p) if p.is_file() else shutil.which(name)


def render(body: str, is_env: bool, fg: str) -> tuple[Path | None, str | None]:
    out = CACHE / (hashlib.sha256(f'{body}\0{is_env}\0{fg}'.encode()).hexdigest()[:24] + '.png')
    if out.exists():
        return out, None
    CACHE.mkdir(parents=True, exist_ok=True)
    math = body if is_env else f'$\\displaystyle {body}$'
    doc = '\\documentclass{article}\\usepackage{amsmath,amssymb}\\pagestyle{empty}\n' \
          f'\\begin{{document}}\n{math}\n\\end{{document}}\n'
    r, g, b = (int(fg[i:i + 2], 16) / 255 for i in (0, 2, 4))
    with tempfile.TemporaryDirectory(prefix='kitty-latex-') as d:
        Path(d, 'e.tex').write_text(doc)
        p = subprocess.run([find_tool('latex'),'-interaction=nonstopmode', '-halt-on-error', 'e.tex'],
                           cwd=d, capture_output=True, text=True, timeout=30)
        if p.returncode:
            return None, next((ln for ln in p.stdout.splitlines() if ln.startswith('!')), 'erro do latex')
        p = subprocess.run([find_tool('dvipng'),'-q', '-T', 'tight', '-D', '180', '-bg', 'Transparent',
                            '-fg', f'rgb {r:.3f} {g:.3f} {b:.3f}', '-o', str(out), 'e.dvi'],
                           cwd=d, capture_output=True, text=True, timeout=30)
        if p.returncode:
            return None, f'dvipng: {p.stderr.strip()[:200]}'
    return out, None


CORNERS = set('┌┐└┘├┤┬┴┼╭╮╰╯')
VBORDER = set('│┃║') | CORNERS
HBORDER = set('─━═') | CORNERS


def split_panes(lines: list[str]) -> list[list[str]]:
    """Separa panes de multiplexadores (zellij, tmux), recursivamente:
    colunas onde a maioria das fileiras tem borda vertical, e fileiras feitas
    quase só de borda horizontal, viram divisórias."""
    if not any(ln.strip() for ln in lines):
        return []
    width = max(map(len, lines))
    rows = sum(bool(ln.strip()) for ln in lines)
    vcuts = [c for c in range(width)
             if sum(len(ln) > c and ln[c] in VBORDER for ln in lines) > rows * 0.6]
    if vcuts:
        edges = [-1, *vcuts, width]
        parts = [[ln[a + 1:b] for ln in lines] for a, b in zip(edges, edges[1:]) if b - a > 1]
    else:
        def is_hborder(ln: str) -> bool:
            s = ln.strip()
            return len(s) >= width * 0.5 and sum(ch in HBORDER for ch in s) >= len(s) * 0.6
        hcuts = [i for i, ln in enumerate(lines) if is_hborder(ln)]
        if not hcuts:
            return [lines]
        edges = [-1, *hcuts, len(lines)]
        parts = [lines[a + 1:b] for a, b in zip(edges, edges[1:]) if b - a > 1]
    return [p for part in parts for p in split_panes(part)]


def strip_gutter(lines: list[str]) -> str:
    """Remove números de linha (Helix etc.) se a maioria das linhas os tem;
    senão fórmulas de várias linhas os incluem."""
    gutter = re.compile(r'^\s*\d+\s')
    if sum(bool(gutter.match(ln)) for ln in lines) > sum(bool(ln.strip()) for ln in lines) / 2:
        lines = [gutter.sub('', ln, count=1) for ln in lines]
    return '\n'.join(lines)


def viewer(path: str, fg: str) -> None:
    import termios
    import tty
    from kitty.constants import kitten_exe

    raw = Path(path).read_text()
    os.unlink(path)
    text = '\n\n'.join(strip_gutter(p) for p in split_panes(re.split(r'\r\n?|\n', raw)))
    seen, items = set(), []
    for m in PATTERN.finditer(text):
        body = (m['env'] or m['a'] or m['b'] or m['c'] or m['d']).strip()
        if body and body not in seen:
            seen.add(body)
            items.append((' '.join(m[0].split()), body, m['env'] is not None))

    print(f'\x1b[1mFórmulas na tela: {len(items)}\x1b[m\n')
    missing = [t for t in ('latex', 'dvipng') if not find_tool(t)]
    if missing:
        items = []
        print(f'\x1b[31mNão encontrado: {", ".join(missing)}.\x1b[m\n'
              'Instale um TeX Live com dvipng (no Nix: texliveSmall.withPackages (ps: [ps.dvipng]))\n'
              'ou rode o rebuild da config para gerar o caminho correto.\n')
    for i, (src, body, is_env) in enumerate(items, 1):
        print(f'\x1b[2m{i}. {src if len(src) <= 90 else src[:89] + "…"}\x1b[m', flush=True)
        png, err = render(body, is_env, fg)
        if png:
            subprocess.run([kitten_exe(), 'icat', '--align=left', '--stdin=no', str(png)])
        else:
            print(f'   \x1b[31m{err}\x1b[m')
        print()
    print('\x1b[2m[q / Esc / Enter] fechar\x1b[m', end='', flush=True)

    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        while os.read(fd, 1) not in (b'q', b'\x1b', b'\r', b'\x03'):
            pass
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)


if __name__ == '__main__':
    viewer(sys.argv[1], sys.argv[2])
