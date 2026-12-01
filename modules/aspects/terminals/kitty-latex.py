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
PATTERN = re.compile(
    r'\$\$(?P<a>.+?)\$\$|\\\[(?P<b>.+?)\\\]|\\\((?P<c>.+?)\\\)'
    r'|(?P<env>\\begin\{(?P<n>(?:equation|align|gather|multline)\*?)\}.+?\\end\{(?P=n)\})'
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
        f.write(w.as_text())  # só a tela visível
    c = get_options().foreground
    subprocess.Popen(
        [kitten_exe(), 'panel', '--edge=center-sized', '--lines=30', '--columns=100',
         '--layer=overlay', '--focus-policy=exclusive', '--class=kitty-latex',
         '-o', 'background_opacity=1',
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


def viewer(path: str, fg: str) -> None:
    import termios
    import tty
    from kitty.constants import kitten_exe

    text = Path(path).read_text()
    os.unlink(path)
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
