[![Sanity](https://github.com/omercsp/simple-build-system/actions/workflows/sanity.yml/badge.svg?branch=master)](https://github.com/omercsp/simple-build-system/actions/workflows/sanity.yml)

# Simple build system
SBS is a lightweight build system for C/C++ projects using GNU Make and either GNU compilers (`gcc`/`g++`) or LLVM compilers (`clang`/`clang++`). It is intended for users who want an easy-to-install, easy-to-configure build system that doesn't require writing complex Makefiles, has minimal dependencies and doesn't add extra generation steps to the build process. SBS strives for simplicity and ease of use, turning most build settings into straightforward configuration and sparing the coder the need to write Makefile rules—or, for the most part, even to understand how Makefiles work.

Partial list of SBS features:
- Simple compilation and linking settings
- Build flavors (Debug/Release and custom configurations)
- Automatic header dependency tracking
- Multi-folder project support, with full control over parallel and sequential build order
- Clean separation of sources and build outputs

# Table of Contents
  - [Target systems](#target-systems)
  - [Dependencies](#dependencies)
  - [Installation](#installation)
  - [Quick start example](#quick-start-example)
  - [SBS basics](#sbs-basics)
    - [Modules](#modules)
    - [Build output and artifacts](#build-output-and-artifacts)
    - [Building and cleaning](#building-and-cleaning)
  - [Build configuration](#build-configuration)
    - [Name](#name)
    - [Binary artifact type](#binary-artifact-type)
      - [Executable](#executable)
      - [Shared library](#shared-library)
      - [Static library](#static-library)
      - [None](#none)
    - [Source files](#source-files)
      - [White space in source names and paths](#white-space-in-source-names-and-paths)
    - [Build flavors](#build-flavors)
      - [SBS internal flavors](#sbs-internal-flavors)
    - [Build output](#build-output)
    - [Compilers suite](#compilers-suite)
    - [Source file suffixes](#source-file-suffixes)
    - [Linker](#linker)
    - [Compilation settings](#compilation-settings)
      - [Headers search path (include directories)](#headers-search-path-include-directories)
      - [Preprocessor definitions](#preprocessor-definitions)
      - [Compiler warnings](#compiler-warnings)
      - [Pthread support](#pthread-support)
      - [Header dependencies](#header-dependencies)
      - [Overriding all compilation flags](#overriding-all-compilation-flags)
    - [Link settings](#link-settings)
      - [Linking with other libraries](#linking-with-other-libraries)
      - [Libraries search path](#libraries-search-path)
      - [External objects and extra link dependencies](#external-objects-and-extra-link-dependencies)
      - [Overriding all link flags](#overriding-all-link-flags)
  - [Sub-modules](#sub-modules)
    - [Sub-modules build order](#sub-modules-build-order)
    - [Example](#example)
  - [Invocation and Makefiles naming](#invocation-and-makefiles-naming)
  - [SBS debugging and output control](#sbs-debugging-and-output-control)
    - [Checking SBS version](#checking-sbs-version)
    - [Variables dump](#variables-dump)
    - [Verbose output](#verbose-output)
    - [Suppressing messages](#suppressing-messages)
  - [Misc](#misc)
    - [Pre-build, post-build, clean hooks and external dependencies](#pre-build-post-build-clean-hooks-and-external-dependencies)
      - [Steps execution order](#steps-execution-order)
    - [Inclusion of `module.inc.mk` in a complex project structure](#inclusion-of-moduleincmk-in-a-complex-project-structure)


# Target systems
SBS was built specifically for Linux, which is the only platform on which SBS is officially verified. That said, although not officially supported, SBS is likely usable on any GNU-based system.

# Dependencies
SBS assumes GNU Make, Bash, standard coreutils, and either the GCC or Clang compiler suite (including `ar` for static libraries, plus `tput` for variable dumps) are installed. No other packages or external tools are required.

# Installation
Using SBS requires copying a single file: `module.inc.mk`. From that point on, it's just a matter of configuring your build by writing small, simple Makefiles.

# Quick start example
In a folder named `project`, create a file named `main.c`. Here's a small example for you to paste:
```c
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv)
{
        printf("Simple-Build-System hello world!\n");
        return EXIT_SUCCESS;
}
```
Place the `module.inc.mk` file in the `project` folder.

Now it's time to tell SBS what to build and how. Add a `Makefile` to the same directory. Don't worry—it's going to be much smaller and much simpler than your usual Makefile. No rules are required, only basic settings to guide SBS. Just 3 lines are needed:

1. The name of the binary we want to build
2. The list of source files to compile and link—in our example, a single source file, `main.c`
3. Inclusion of the `module.inc.mk` file placed in the directory during installation

Here's how such a Makefile looks:
```makefile
MODULE_NAME := my_prog
MODULE_SRCS := main.c

include module.inc.mk
```
That's it! The build setup is complete, and you are ready to build the project and run the executable.

First, let's build the project by running `make`. If there are no compilation errors, the output should look like this:
```bash
project $ make
Building 'my_prog'
CC	main.c
LD	my_prog
project $
```

Now is a good time to examine what happened in the project directory. Listing its contents reveals a few new files:
```bash
project $ tree
.
├── main.c
├── Makefile
├── module.inc.mk
└── obj
    └── dbg
        ├── main.c.d
        ├── main.c.o
        └── my_prog

2 directories, 6 files
```

A new directory named `obj` was created in the project directory. All build outputs are placed under that folder, including `my_prog`, the built executable. The `dbg` subfolder indicates that the debug flavor was used—this is the default SBS behavior and can be configured. The `*.d` files are compiler-generated dependency files that ensure source files are recompiled whenever an included header changes. Don't worry if you are unfamiliar with dependency files; SBS handles them behind the scenes.

To run your program, invoke `obj/dbg/my_prog` from the project directory:

```bash
project $ obj/dbg/my_prog
Simple-Build-System hello world!
project $
```

And that concludes the basic usage of SBS.
Browse the `test/` folder in the SBS git repository for more advanced examples.

# SBS basics
## Modules
In SBS terms, a module is a unit configured by a single Makefile that compiles a group of source files (if any) into a single binary output—referred to as an *artifact*—and/or coordinates sub-modules. In its simplest and most common form, a module consists of source files sitting in one folder alongside an SBS Makefile. More advanced setups can pull in source files from multiple folders, build sub-modules before, alongside, or after the current module, and run custom pre/post build and clean steps.

## Build output and artifacts
A build produces object files, header dependency files, and linked binaries. Usually you mainly care about the linked binary; SBS refers to these final binary outputs as `artifacts`.

## Building and cleaning
Every SBS Makefile automatically defines two standard Make targets:
- `all` (the default target when running `make`) — builds the module, its sub-modules, and any configured build hooks. Parallel builds (`make -j` or `make -j<N>`) are supported out of the box.
- `clean` (`make clean`) — removes the module's compiled object files, `.d` dependency files, and linked artifact for the active flavor, and recursively cleans all configured sub-modules.

When doing a parallel rebuild, run `make clean` and `make -j` as two separate commands rather than `make clean all -j<N>`—running `clean` and `all` concurrently in the same parallel invocation can race deletion against compilation (SBS prints a warning if you combine them).

# Build configuration
For basic to intermediate use of SBS, no Makefile rules are needed. Almost all SBS settings are defined using standard GNU Make `<SETTING> := <VALUE>` assignments, so it helps to think of SBS Makefiles as configuration files rather than traditional Makefiles.

There are quite a few settings, giving you control over many aspects of the build. Guidelines and the most common settings are covered below. **For a complete reference of every setting and its documentation, see [Makefile.skel](Makefile.skel)**.

After defining the module's settings, the Makefile must `include` the `module.inc.mk` file. Make sure the `include` directive comes *after* your `MODULE_*` settings.

A minimal SBS Makefile looks like this:

```makefile
include module.inc.mk
```

Granted, such a Makefile won't compile anything (aside from politely announcing `Building '<dir>'`), so let's look at a slightly richer one:

```makefile
include ../config.mk

MODULE_NAME := mylibrary
MODULE_BIN_TYPE := shared
MODULE_SRCS := file1.c file2.c file3.c file4.c
MODULE_CDEFS += MY_DEF=10
MODULE_POST_SUB_MODULES := mylibrary_tester
MODULE_VERBOSE := 1
MODULE_ARTIFACT_DIR := /path/to/another/folder

include ../module.inc.mk
```

Most of these settings are optional and used only when needed. In the example above, `MODULE_CDEFS += MY_DEF=10` adds a preprocessor definition via `-DMY_DEF=10`, and `MODULE_POST_SUB_MODULES := mylibrary_tester` tells SBS to run `make -C mylibrary_tester` once `mylibrary` finishes building.

Internally, SBS defines variables and Make targets prefixed with `sbs` and `SBS`. Avoid using these prefixes for your own variables and targets so nothing clashes.

Upon including `module.inc.mk`, SBS populates a set of internal `SBS_*` variables that you can read *after* the `include` line if needed—for example, `SBS_OBJS` holds the full list of the module's object files. To inspect all internal variables for a module, run `make sbs_dump_internals` (see [SBS debugging and output control](#sbs-debugging-and-output-control)).

---
**NOTE**

Some configuration details might look intimidating if you haven't spent much time around build systems. For day-to-day tasks, getting things working is very straightforward even without knowing every detail under the hood—so don't fret.

---

## Name
The module's name serves as the base name for its linked artifact and is printed in build status titles. Configure it with `MODULE_NAME`. When `MODULE_NAME` is left unset, SBS uses the module directory's basename—so an unnamed module in `/dir0/dir1/dir2` gets the name `dir2`.

## Binary artifact type
A module's binary type determines what kind of artifact the build produces. SBS supports 4 types—executables, shared libraries, static libraries, and none—controlled via `MODULE_BIN_TYPE`.

### Executable
With `MODULE_BIN_TYPE := exec` (the default when `MODULE_BIN_TYPE` is not set), SBS builds an executable named `<MODULE_NAME>`. The `exec` type does not add extra build flags.

### Shared library
With `MODULE_BIN_TYPE := shared`, SBS builds a shared library where:
- Artifact file name is set to `lib<MODULE_NAME>.so`
- Compilation flags are appended with `-fPIC`
- Link flags are appended with `-shared`

Refer to the selected compiler suite's documentation for further details.

### Static library
With `MODULE_BIN_TYPE := static`, SBS builds a static archive where:
- Artifact file name is set to `lib<MODULE_NAME>.a`
- Archive command uses `ar -rsc` (or `ar -rscv` when `MODULE_VERBOSE` is `1`)

Refer to `ar` documentation for further details.

### None
With `MODULE_BIN_TYPE := none`, SBS compiles all source files in `MODULE_SRCS` into object files without linking an artifact. This is handy when compiling shared object collections consumed by other modules (see [`MODULE_EXTERN_OBJS`](#external-objects-and-extra-link-dependencies)), and does not add extra build flags.

## Source files
A module's source files are listed in `MODULE_SRCS` as a space-separated list of paths. Every source file must carry a recognized C or C++ suffix (such as `c`, `C`, `cpp`, `cxx`, etc.; see [Source file suffixes](#source-file-suffixes)).

Source files can reside inside the module directory or anywhere else on disk. Their corresponding object files are always placed under the module's own `obj/<FLAVOR>` directory, so the same source file can safely be compiled by multiple modules—even with different flags—without colliding.

### White space in source names and paths
Due to GNU Make limitations, SBS does not support source file names or paths containing whitespace.

## Build flavors
Flavors distinguish between different build configurations and keep their outputs separate. Set the active flavor with `MODULE_FLAV`. Aside from [SBS internal flavors](#sbs-internal-flavors), a flavor simply selects the output subdirectory: `MODULE_FLAV := myflav` places build outputs under `obj/myflav` inside the module directory, leaving you free to attach whatever flags you want to that flavor.

Every SBS build uses a single-word flavor name. If `MODULE_FLAV` is not set, SBS defaults to `dbg` (see below).

---
**NOTE**

The concept of flavors—or "build configurations", as other tools call them—isn't unique to SBS, and there are plenty of ways to organize them: per-flavor config files selected by symlinks, a shared `config.mk` branching on `MODULE_FLAV`, or passing `MODULE_FLAV=rel` in the environment or on the `make` command line. To get started, SBS's built-in flavors cover the vast majority of projects.

---

### SBS internal flavors
SBS provides two built-in flavors—debug and release—that automatically add standard compiler flags:
- Debug (`dbg`) — `-g -O0 -DDEBUG=1 -D__DEBUG__=1`
- Release (`rel`) — `-O3`

If you are unfamiliar with these compiler options, refer to your compiler's documentation.

To use the `dbg` or `rel` flavor names *without* having SBS inject those default flags (for instance, when managing optimization flags yourself), set `MODULE_USE_DEF_FLAV := 0`.

## Build output
A module build produces up to 3 kinds of files:

1. Object files (`*.o`)
2. The target artifact (executable or library)
3. Dependency files (`*.d`; see [Header dependencies](#header-dependencies))

By default, all outputs live under `<MODULE_PATH>/obj/<FLAVOR>`. You can redirect the linked artifact to another folder with `MODULE_ARTIFACT_DIR`. By default, `MODULE_ARTIFACT_DIR` is used as given (relative to the module directory, or as an absolute path).

If you set `MODULE_ARTIFACT_DIR_REL := 1`, SBS instead interprets `MODULE_ARTIFACT_DIR` relative to the project root directory (the directory containing `module.inc.mk`). This is especially convenient in multi-module projects that collect shared or static libraries into a single top-level `lib/<FLAVOR>` folder for other modules to link against.

## Compilers suite
SBS supports both GCC and Clang. By default, SBS uses GCC (`gcc`/`g++`). Set `MODULE_CSUITE := clang` to build and link with Clang (`clang`/`clang++`).

## Source file suffixes
SBS decides whether to compile a source file as C or C++ from its file extension:
1. Default C suffixes: `c` and `C` (configurable via `MODULE_C_SUFFIXES`).
2. Default C++ suffixes: `cpp`, `cxx`, `cc`, `CC`, `CXX` and `CPP` (configurable via `MODULE_CXX_SUFFIXES`).

Setting `MODULE_C_SUFFIXES` or `MODULE_CXX_SUFFIXES` replaces the default suffix list for that language, so be sure to include every suffix used by the module's sources.

## Linker
By default, SBS picks the linker driver automatically from `MODULE_SRCS`: if any source file has a C++ suffix, the C++ compiler driver (`g++` or `clang++`) links the artifact; otherwise the C compiler driver (`gcc` or `clang`) is used. That does the right thing almost all the time, and when you need something specific you can override the linker tool explicitly with `MODULE_LD`.

## Compilation settings
`MODULE_CFLAGS` lets you append arbitrary flags to every object compilation command in the module.

For common options—header search paths, preprocessor macros, warnings, pthreads, and dependency generation—SBS also provides dedicated settings. Preferring the dedicated settings usually keeps Makefiles cleaner and easier to read than stuffing everything into `MODULE_CFLAGS`, though either style works.

### Headers search path (include directories)
Add header search directories with `MODULE_INCLUDE_DIRS` (paths used as written) and `MODULE_PROJECT_INCLUDE_DIRS` (paths relative to the project root directory where `module.inc.mk` lives). Both accept a space-separated list of directories, turning each `<DIR>` into `-I<DIR>` (or `-I<PROJECT_ROOT>/<DIR>`).

For example:
```makefile
MODULE_INCLUDE_DIRS := some_dir/include other_dir/include
MODULE_PROJECT_INCLUDE_DIRS := common/include
```
yields `-Isome_dir/include -Iother_dir/include -I<PROJECT_ROOT>/common/include` in the compilation command.

### Preprocessor definitions
Add preprocessor macros with `MODULE_CDEFS`, a space-separated list where each `<DEF>` entry yields `-D<DEF>`:

```makefile
MODULE_CDEFS := _GNU_SOURCE USE_LOG=0
```
yields `-D_GNU_SOURCE -DUSE_LOG=0`.

### Compiler warnings
Control compiler warnings with `MODULE_CWARNS`, a space-separated list where each `<WARN>` entry yields `-W<WARN>`:

```makefile
MODULE_CWARNS := no-import format
```
yields `-Wno-import -Wformat`.

### Pthread support
Both GCC and Clang enable POSIX threads via `-pthread` during compilation and linking. Setting `MODULE_USE_PTHREAD := 1` adds `-pthread` to the module's compilation flags and (for executables and shared libraries) linking flags.

### Header dependencies
By default, SBS passes `-MMD -MP` to the compiler and includes the resulting `.d` files so editing a header recompiles the affected sources automatically. Set `MODULE_DEP_FLAGS := 0` to disable dependency file generation.

Consult your compiler's documentation for more details on `-MMD -MP`.

### Overriding all compilation flags
`MODULE_CFLAGS_OVERRIDE` replaces *all* compilation flags—both user settings (`MODULE_CFLAGS`, `MODULE_CDEFS`, `MODULE_CWARNS`, include dirs, `-pthread`, `-MMD -MP`) and flavor defaults. If you find yourself reaching for this setting often, you are probably either fighting SBS or in need of a more specialized build system.

## Link settings
Just like `MODULE_CFLAGS` for compilation, `MODULE_LDFLAGS` appends arbitrary flags to the module's link command.

SBS also offers dedicated settings for linking libraries, library search paths, external object files, and extra link prerequisites.

### Linking with other libraries
Specify libraries to link against with `MODULE_LIBS`, a space-separated list where each `<LIB>` entry yields `-l<LIB>`:

```makefile
MODULE_LIBS := m uuid
```
yields `-lm -luuid` at the end of the link command (placed after the module's object files so static library symbol resolution works as expected).

### Libraries search path
Add library search directories with `MODULE_LIB_DIRS` (paths used as written) and `MODULE_PROJECT_LIB_DIRS` (paths relative to the project root directory where `module.inc.mk` lives). Each `<DIR>` yields `-L<DIR>` (or `-L<PROJECT_ROOT>/<DIR>`):

```makefile
MODULE_LIB_DIRS := /opt/external_project0 /opt/external_project1
MODULE_PROJECT_LIB_DIRS := lib/$(MODULE_FLAV)
```

### External objects and extra link dependencies
Two additional settings help when wiring artifacts across custom build steps or `none`-type modules:
- `MODULE_EXTERN_OBJS` — space-separated list of pre-built `.o` object files compiled outside this module. SBS links them into the module's artifact and treats them as link prerequisites, without compiling or cleaning them itself.
- `MODULE_BIN_DEPS` — space-separated list of extra files or targets (for example, a linker script or a locally built library file) that should trigger relinking whenever they are updated.

### Overriding all link flags
`MODULE_LDFLAGS_OVERRIDE` replaces `MODULE_LDFLAGS` and SBS-generated linker flags (such as `-shared` and `-pthread`). Note that `MODULE_LIBS`, `MODULE_LIB_DIRS`, and `MODULE_PROJECT_LIB_DIRS` are *not* overridden—they are still appended after the object files.

# Sub-modules
A module may declare sub-modules to organize multi-directory projects and build hierarchies. A sub-module is simply a directory containing a Makefile (it doesn't even have to use SBS itself) and is built under the hood via `make -C <DIR>` (and cleaned via `make -C <DIR> clean`). A module can also act as a *pseudo-module*—defining no `MODULE_SRCS` of its own and existing purely to orchestrate sub-modules.

SBS provides three settings to schedule sub-modules relative to the current module:
- `MODULE_PRE_SUB_MODULES` — directories built *before* the current module and `MODULE_SUB_MODULES`.
- `MODULE_SUB_MODULES` — directories built *alongside* the current module.
- `MODULE_POST_SUB_MODULES` — directories built *after* the current module and `MODULE_SUB_MODULES`.

## Sub-modules build order
SBS wires sub-modules directly into Make's dependency graph in three stages:
1. All sub-modules in `MODULE_PRE_SUB_MODULES`
2. The current module's artifact together with all sub-modules in `MODULE_SUB_MODULES`
3. All sub-modules in `MODULE_POST_SUB_MODULES`

When running a parallel build (`make -j`), everything within the same stage runs concurrently: all `MODULE_PRE_SUB_MODULES` build in parallel, then—once every one of them finishes—the parent module and all `MODULE_SUB_MODULES` build in parallel, and finally all `MODULE_POST_SUB_MODULES` build in parallel. Without `-j`, Make visits targets in each stage one after another.

To enforce an order *within* the same stage, add a regular Make prerequisite line between those sub-modules. For example, if `sm0`, `sm1`, and `sm2` are in `MODULE_SUB_MODULES` and `sm1` must finish before `sm0` starts:

```makefile
MODULE_SUB_MODULES := sm0 sm1 sm2

sm0: sm1
```

## Example
Given the following Makefile:

```makefile
MODULE_SRCS := main.cpp
MODULE_NAME := my_prog
MODULE_PRE_SUB_MODULES := pre_order
MODULE_SUB_MODULES := unordered0 unordered1
MODULE_POST_SUB_MODULES := post_order

include module.inc.mk
```

Running `make` sequentially (without `-j`) builds the targets stage by stage:
1. `pre_order`
2. `unordered0`
3. `unordered1`
4. `my_prog` (in the same middle stage as `unordered0` and `unordered1`, visited after them sequentially)
5. `post_order`

Running `make -j` builds each stage in parallel:
1. `pre_order`
2. `my_prog` (current module), `unordered0`, and `unordered1` concurrently
3. `post_order`

# Invocation and Makefiles naming
By convention, name each module's file `Makefile` (one per module directory) and invoke builds in either of the usual GNU Make ways:
1. Enter the module directory and run `make`
2. Run `make -C <MODULE_DIR>` from anywhere

If you ever need a custom filename invoked via `make -f <FILENAME>`, SBS supports that too, with two caveats worth keeping in mind:
1. Sub-modules are always invoked with `make -C <SUBMODULE>`, which looks for a default `Makefile` in the sub-module directory.
2. Keeping multiple Makefiles in the same directory (say, `Makefile.A` and `Makefile.B`) requires care so their object files and artifacts don't trample each other—usually separate module directories or flavors are a much happier path.

# SBS debugging and output control
In the rare and unheard-of case of a buggy build, SBS ships with a few handy inspection and output controls.

## Checking SBS version
Run `make sbs_version` in any SBS module directory to print the version of `module.inc.mk` in use.

## Variables dump
SBS defines diagnostic targets that print the active configuration and internal variables in a formatted table:
- `sbs_dump_internals` — shows the internal `SBS_*` variables derived by `module.inc.mk` (all of which are also available to read in your Makefile *after* `include module.inc.mk`).
- `sbs_dump_module_vars` — shows the module's basic `MODULE_*` compile and link settings.
- `sbs_dump_module_submodules` — shows `MODULE_PRE_SUB_MODULES`, `MODULE_SUB_MODULES`, and `MODULE_POST_SUB_MODULES`.
- `sbs_dump_module_build_steps` — shows `MODULE_PRE_BUILD`, `MODULE_POST_BUILD`, `MODULE_PRE_CLN`, and `MODULE_POST_CLN`.
- `sbs_dump_module` — runs all three `sbs_dump_module_*` targets above.
- `sbs_dump_all` — runs both `sbs_dump_module` and `sbs_dump_internals`.

These dump targets are especially helpful when Makefiles include shared configuration files (a common pattern for flavors). Two optional variables refine what gets printed on the command line:
- `SBS_FORCE_DBG=1` — by default, empty variables are omitted to keep output uncluttered; pass `SBS_FORCE_DBG=1` to list empty variables too (e.g. `make SBS_FORCE_DBG=1 sbs_dump_module_vars`).
- `SBS_DBG_TERMS=<SUBSTR>` — filters output to variables whose name contains `<SUBSTR>` (e.g. `make SBS_DBG_TERMS=CFLAGS sbs_dump_all`).

Long multi-word values are automatically wrapped to fit the terminal width (`COLUMNS` overrides the detected width, defaulting to 80 columns in headless runs).

## Verbose output
Setting `MODULE_VERBOSE := 1` (in the Makefile or on the `make` command line) prints the full compiler, linker, archiver, and `rm` commands instead of the compact `CC`/`CXX`/`LD`/`AR` lines. On the quick start example, `MODULE_VERBOSE=1` produces output along these lines:
```bash
project $ make clean; make MODULE_VERBOSE=1
Cleaning 'my_prog'
Building 'my_prog'
gcc -MMD -MP -g -O0 -DDEBUG=1 -D__DEBUG__=1 -c /home/user/project/main.c -o /home/user/project/obj/dbg/main.c.o
gcc  -o /home/user/project/obj/dbg/my_prog /home/user/project/obj/dbg/main.c.o
```

## Suppressing messages
SBS prints status banners (`Building '<name>'`, `Cleaning '<name>'`, `Rebuilding '<name>'`) when entering a module, as well as a warning when a parallel rebuild (`make clean all -j<N>`) is requested. You can silence specific SBS messages by listing their IDs in `MODULE_MSG_SUPRESS` (space-separated, set in the Makefile, environment, or command line):
- `build_title` — suppresses the `Building` / `Cleaning` / `Rebuilding` title lines.
- `parallel_rebuild_wrn` — suppresses the `make clean all -j<N>` race-condition warning.

```makefile
MODULE_MSG_SUPRESS := build_title
```

# Misc
## Pre-build, post-build, clean hooks and external dependencies
When you need custom actions around a build or clean, SBS lets you hook your own Make targets into the dependency graph (this is the one place where you write standard Make rules yourself):
- `MODULE_EXT_DEPS` — Make targets or files that the *entire* module build depends on. They finish before anything else starts, including `MODULE_PRE_BUILD`, sub-modules, and object compilation.
- `MODULE_PRE_BUILD` — Make targets executed before the module and any of its sub-modules are built (after `MODULE_EXT_DEPS`).
- `MODULE_POST_BUILD` — Make targets executed after the module and all of its sub-modules have finished building.
- `MODULE_PRE_CLN` — Make targets executed before the module's artifact and sub-modules are cleaned.
- `MODULE_POST_CLN` — Make targets executed after the module's artifact and sub-modules have been cleaned. *(Note: post-clean targets must never list `clean` itself as a prerequisite, as `clean` depends on them.)*

For example, to print a banner before building a module:

```makefile
MODULE_PRE_BUILD := display_message

display_message:
	@echo "This is displayed at the beginning of the module's build"
```

### Steps execution order
Multiple targets may be listed in `MODULE_PRE_BUILD`, `MODULE_POST_BUILD`, `MODULE_PRE_CLN`, or `MODULE_POST_CLN`. SBS enforces the barrier between stages (all pre-steps finish before the main stage, and all post-steps wait for the main stage), while treating targets *within* the same list as independent—SBS does not impose an order based on list position.

Without `-j`, Make typically runs them in the order listed. Under a parallel build (`make -j`), targets in the same list may run concurrently. Whenever one hook target depends on another, declare that dependency explicitly:

```makefile
MODULE_PRE_BUILD := gen_headers gen_tables

gen_tables: gen_headers
```

## Inclusion of `module.inc.mk` in a complex project structure
Because GNU Make evaluates `include` before SBS is loaded, SBS cannot automatically guess the path to `module.inc.mk`—each Makefile needs to point to it. Placing `module.inc.mk` at your project root is recommended, as SBS uses `module.inc.mk`'s directory as `<PROJECT_ROOT>` for `MODULE_PROJECT_INCLUDE_DIRS`, `MODULE_PROJECT_LIB_DIRS`, and `MODULE_ARTIFACT_DIR_REL`.

External tools can save you from maintaining relative `../../module.inc.mk` paths across deeply nested folders. In a Git repository, for instance, placing `module.inc.mk` at the repository root lets every module in the tree use the exact same two lines:

```makefile
PROJ_ROOT := $(shell git rev-parse --show-toplevel)
include $(PROJ_ROOT)/module.inc.mk
```
Other version-control systems or environment variables can be used in a similar spirit.
