# Petri Net Toolbox – PNTui (redesign)

A friendlier user interface for the **Petri Net Toolbox for MATLAB** (v2.4), developed by the
Department of Automatic Control and Industrial Informatics, "Gheorghe Asachi" Technical University of Iași
([pntool.ac.tuiasi.ro](https://www.pntool.ac.tuiasi.ro/)).

PNTui adds a light theme, new icons, Undo/Redo, rotate and delete actions, keyboard shortcuts and clearer
arc drawing. The interface labels and menus are in Romanian. The toolbox logic is untouched.

> [!IMPORTANT]
> This repository **does not include the original toolbox**. The Petri Net Toolbox license does not allow
> redistribution, so only my own files are published here. Download the toolbox from the
> [official website](https://www.pntool.ac.tuiasi.ro/), then add these files on top of it.

## What's new

The toolbox logic (simulation, analysis, XML saving) is **not modified**: the original `.p` files stay
the same. PNTui is a layer on top of the existing window.

| Before | Now |
|---|---|
| Gray theme, unlabeled buttons | Light theme (`#F6F8FB`), blue accent, new icons, menus in Romanian |
| New transitions are vertical | New transitions are horizontal; **Rotate** (`R`) changes their orientation |
| No Undo | **Undo / Redo** for every change in Draw mode |
| Indirect deletion | **Delete** (button or `Del`) on the selected place, transition or arc |
| No indication of where an arc starts | The start node is circled, a dashed line follows the mouse, `Esc` cancels |
| Invalid arcs are silently ignored | A place-to-place arc shows an explicit message |
| Tokens added only through a dialog | `+` / `-` on the selected place |
| No visual hints in Explore mode | Enabled transitions get a green outline, the current marking is shown in the hint bar |
| Models saved in the MATLAB folder | Models saved in `Documents/PetriNets` (demo models are copied there on first start) |

### Keyboard shortcuts (Draw mode)

| Key | Action | Key | Action |
|---|---|---|---|
| `V` | select | `R` | rotate transition |
| `P` | place | `Del` | delete |
| `T` | transition | `+` / `-` | add / remove token |
| `A` | arc | `Esc` | cancel arc |
| `E` | edit | `Ctrl/Cmd+Z` | undo |
| `J` | token | `Ctrl+Y` or `Ctrl/Cmd+Shift+Z` | redo |

## Files

| File | Role |
|---|---|
| `PNTui.m` | the new interface (theme, icons, Undo/Redo, shortcuts, translations) |
| `pntool.m` | new launcher: prepares PNTui, starts the original toolbox, applies the interface |

## Installation

Requirements: MATLAB (tested on R2026a, macOS) and Petri Net Toolbox 2.4 installed.

1. Download and install the Petri Net Toolbox from [pntool.ac.tuiasi.ro](https://www.pntool.ac.tuiasi.ro/).
2. Back up the `petrinet2.4` folder.
3. In the `petrinet2.4` folder, rename `pntool.p` to `pntool_core.p`.
4. Copy `PNTui.m` and `pntool.m` from this repository into `petrinet2.4`.
5. *(optional)* In `PNTconfig.txt`, change the `Background` line to get the light background:
   ```text
   Background=[0.965 0.973 0.984];
   ```
6. In MATLAB, run:
   ```matlab
   rehash toolboxcache
   pntool
   ```

The classic interface is still available at any time with `pntool_core`.

### Uninstall

Delete `pntool.m` and `PNTui.m`, then rename `pntool_core.p` back to `pntool.p`.

## Known limitations

- The toolbox's internal dialogs (Edit Place, Edit Transition, etc.) remain in English.
- Undo/Redo works only in Draw mode and may reset the zoom.
- Rotating reloads the model from a snapshot (about 0.4 s), because the toolbox does not redraw arcs on rotation.
- Tested only on macOS. The code uses common MATLAB functions, but it has not been run on Windows or Linux yet.

## Credits and license

**Petri Net Toolbox for MATLAB** © 2001–2016 PNTool Team, "Gheorghe Asachi" Technical University of Iași.
All rights to the toolbox belong to its authors. This project is an unofficial redesign, made for
educational purposes, and is not affiliated with the toolbox authors.

The files in this repository (`PNTui.m`, `pntool.m`) are written by me and may only be used together with
a legally obtained copy of the toolbox.
