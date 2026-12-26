<p align="center"><img src="assets/banner.svg" width="100%" alt="LinuxDev Environment — Fedora, Neon Haze 2049" /></p>

<p align="center">Meu ambiente de desenvolvimento Linux, inspirado no <a href="https://github.com/joaostack/WinDev-Environment">WinDev-Environment</a>.</p>

## Sumário

- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Perfis](#perfis)
- [Terminal](#terminal)
- [Neovim](#neovim)
- [Fontes e desktop](#fontes-e-desktop)
- [Backups e segurança](#backups-e-segurança)
- [Testes](#testes)

## Requisitos

Fedora Linux com DNF/RPM, Bash e acesso à internet para instalar pacotes e
buscar os repositórios. Execute como usuário normal. O script utiliza sudo
apenas para o DNF quando faltam pacotes. O Neovim da configuração requer
versão 0.12 ou superior. As fontes Nerd Font são recomendadas para os ícones.

## Instalação

```bash
git clone https://github.com/joaostack/LinuxDev-Environment.git
cd LinuxDev-Environment
bash install.sh --dry-run
bash install.sh --apply
```

Sem argumentos, o script apenas mostra o plano. A opção `--apply` aplica
as configurações. Nenhum comando altera o GNOME, SELinux, firewall ou
credenciais de Git. Não é necessário executar o script inteiro como root.

## Perfis

| Perfil | Ferramentas |
| --- | --- |
| `core` | Git, curl, Zsh, Starship, tmux, Fastfetch, FZF, eza, bat, ripgrep, Neovim, GCC, Tree-sitter, Python, Node.js/npm e Go |
| `dotnet` (padrão) | Core + .NET SDK 10 |
| `full` | Dotnet + Rust/Cargo e Podman |

```bash
bash install.sh --dry-run --profile full
bash install.sh --apply --profile core
bash install.sh --apply --profile dotnet
```

O perfil define os pacotes do sistema. Os parâmetros `--skip-dotfiles` e
`--skip-nvim` pulam as respectivas configurações, não os pacotes do perfil.
O DNF só instala os RPMs ausentes. Não executa upgrade global.

## Terminal

O instalador reutiliza o projeto [joaostack/dotfiles](https://github.com/joaostack/dotfiles)
em uma revisão fixa, incluindo:

- Oh My Zsh e plugins de sugestões e realce de sintaxe
- Zsh com aliases e FZF, Starship com tema Neon Haze
- tmux com suporte a mouse, splits e barra de status
- Fastfetch personalizado (sem IP e hostname por padrão)

Para testar, abra o terminal e execute:

```bash
exec zsh
fastfetch
tmux
```

Se quiser trocar também a shell de login, use explicitamente
`bash install.sh --apply --set-zsh`. Isso chama `chsh` e pode pedir autenticação.
A configuração não substitui o terminal gráfico.

## Neovim

O editor usa [joaostack-nvim](https://github.com/joaostack/joaostack-nvim),
com NvChad, LSP, autocomplete, Telescope, Treesitter, DAP e tema Bearded Arc.
O instalador mantém um `~/.config/nvim` existente intacto. Uma instalação
nova copia a configuração da revisão fixa. Para substituir uma configuração
anterior com backup, execute:

```bash
bash install.sh --dry-run --replace-nvim
bash install.sh --apply --replace-nvim
```

Abra o Neovim em uma sessão interativa e aguarde a instalação dos plugins.

```vim
:Lazy install
:MasonInstallAll
:TSInstallAll
```

Mason e Treesitter podem precisar de downloads adicionais. O script não
declara que os plugins ou LSPs estão instalados até que o próprio Neovim
conclua essa etapa. Para C#, o projeto inclui easy-dotnet; confirme o SDK
com `dotnet --list-sdks`.

| Atalho | Ação |
| --- | --- |
| Ctrl+S | Salvar |
| Ctrl+B | Explorador |
| Ctrl+P | Buscar arquivos |
| Space f w | Buscar no projeto |
| Space t t | Terminal |
| gd / F2 | Definição / renomear |
| F5 / F9 | Debug / breakpoint |

Consulte o README do editor para todos os atalhos e dependências.

## Fontes e desktop

Instale a fonte **JetBrainsMono Nerd Font** (variante não Mono) usando
[Nerd Fonts](https://www.nerdfonts.com/font-downloads). Extraia a fonte para
`~/.local/share/fonts/`, execute `fc-cache -f` e selecione a fonte no terminal.
O instalador não troca a fonte do desktop automaticamente.

Para um GNOME completo na estética Blade Runner, consulte o projeto separado
[GNOME Neon Haze 2049](https://github.com/joaostack/gnome-neon-haze-2049).
A instalação do LinuxDev não altera nem depende da sessão gráfica.

## Backups e segurança

- Dotfiles: o instalador upstream guarda os arquivos anteriores em
  `${XDG_STATE_HOME:-$HOME/.local/state}/neon-haze-dotfiles/backups/`.
- Neovim: preserve por padrão; com `--replace-nvim`, a configuração antiga
  (inclusive alterações locais) fica em
  `${XDG_STATE_HOME:-$HOME/.local/state}/linuxdev-environment/backups/nvim-*/nvim`.
  A substituição só ocorre após validar o checkout novo.
- Configurações do shell, histórico, tokens e credenciais pessoais não fazem
  parte do repositório. Revise os scripts públicos antes da instalação.
- Dados e plugins do Neovim em XDG_DATA_HOME não são apagados. Faça uma cópia
  adicional antes de alterar ambientes com plugins próprios.

Para restaurar Neovim, feche o editor, mova a configuração atual para um
caminho livre e copie o diretório de backup para o destino original. Leia o
manifesto nos backups de dotfiles antes de restaurar arquivos.

Container: use Podman rootless no perfil full. Não são instalados serviços
privilegiados nem ativado acesso irrestrito ao socket de containers.

## Testes

```bash
bash tests/smoke.sh
bash install.sh --dry-run --profile full
```

Os testes usam diretórios descartáveis e simulam DNF/Git; não alteram seu
ambiente real nem baixam plugins. A instalação inteira em Fedora limpo
deve ser validada em uma VM antes de adotá-la como configuração corporativa.

## Estrutura

```text
install.sh             Entrypoint, opções e plano
lib/common.sh          Validação e checkouts fixos
modules/packages.sh    Perfis RPM
modules/config.sh      Integração dotfiles, Neovim e shell
tests/smoke.sh         Testes isolados
assets/banner.svg      Identidade Neon Haze
```

Construído por **joaostack**, em colaboração com Jarvis (OpenAI).
