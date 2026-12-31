# HTB Machines CLI Wrapper

<!--toc:start-->

- [About](#about)
- [Installation](#installation)
  - [Prerequisites](#prerequisites)
  - [Install Packages](#install-packages)
    - [Ubuntu/Debian](#ubuntudebian)
    - [Fedora](#fedora)
    - [Arch Linux](#arch-linux)
  - [Clone the Repository](#clone-the-repository)
- [Usage](#usage)
- [Important Notes](#important-notes)

<!--toc:end-->

## About

This tool is a CLI wrapper of the [HTB Machines](https://htbmachines.github.io).
This tool allows you to search solved machines by
[S4vitar](https://github.com/s4vitar).

> [!NOTE]
>
> This is a project from the course:
> [Introducción a Linux - Hack4u](https://hack4u.io/curso/introduccion-a-linux).

## Installation

### Prerequisites

- Commands: curl, biome, awk, grep, sed, sha256sum, tput

### Install Packages

#### Ubuntu/Debian

```bash
sudo apt update
sudo apt install curl gawk grep sed coreutils ncurses-bin

# For biome
sudo apt install nodejs npm
sudo npm install -g @biomejs/biome
```

#### Fedora

```bash
sudo dnf install curl gawk grep sed coreutils ncurses

# For biome
sudo dnf install nodejs npm
sudo npm install -g @biomejs/biome
```

#### Arch Linux

```bash
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm \
    curl gawk grep sed coreutils ncurses biome
```

### Clone the Repository

```bash
git clone --depth=1 https://github.com/MrDonkey08/htbmachines.git
cd  htbmachines
```

> [!TIP]
>
> To download the complete repository history remove `--depth=1`

## Usage

```console
$ ./htbmachines.sh -h
Usage:
  htbmachines.sh [OPTION]
  htbmachines.sh [FILTERS]...

Options:
  -h, --help                    Show this help and exit
  -u, --update                  Download or update required files

  -m, --machine     MACHINE     Search by the machine name
  -i, --ip          IP          Search by the machine IP address

  -I, --get-ip      MACHINE     Get the machine's IP
  -y, --youtube     MACHINE     Get the machine's YouTube link

Filters (can be combined; machines must match all of them):
  -d, --difficulty  DIFFICULTY  Filter machines by difficulty
  -o, --os          OS          Filter machines by OS
  -s, --skill       SKILL       Filter machines by skill
```

## Important Notes

- This tool was tested on `GNU bash 5.3.20(1)`
- Arguments are case sensitive
