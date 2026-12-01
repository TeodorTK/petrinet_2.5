# Petri Net Toolbox – PNTui (redesign)

O interfață nouă, mai prietenoasă, pentru **Petri Net Toolbox for MATLAB** (v2.4), dezvoltat de
Departamentul de Automatică și Informatică Industrială, Universitatea Tehnică „Gheorghe Asachi” din Iași
([pntool.ac.tuiasi.ro](https://www.pntool.ac.tuiasi.ro/)).

> *A friendlier, Romanian-language UI layer for the Petri Net Toolbox for MATLAB: light theme, new icons,
> Undo/Redo, rotate/delete, keyboard shortcuts and clearer arc drawing. The toolbox logic is untouched.*

> [!IMPORTANT]
> Acest depozit **nu conține toolbox-ul original**. Licența Petri Net Toolbox interzice redistribuirea lui,
> așa că aici se află doar fișierele scrise de mine. Toolbox-ul îl descarci de pe
> [site-ul oficial](https://www.pntool.ac.tuiasi.ro/), apoi adaugi peste el fișierele de aici.

## Ce aduce

Logica toolbox-ului (simulare, analiză, salvare XML) **nu este modificată**: fișierele `.p` originale
rămân la fel. PNTui este un strat peste fereastra existentă.

| Înainte | Acum |
|---|---|
| Temă gri, butoane fără etichete | Temă deschisă (`#F6F8FB`), accent albastru, iconițe noi, meniuri în română |
| Tranzițiile noi sunt verticale | Tranzițiile noi sunt orizontale; **Rotește** (`R`) le schimbă orientarea |
| Fără Undo | **Undo / Redo** pentru orice modificare în modul Desenare |
| Ștergere indirectă | **Șterge** (buton sau `Del`) pe poziția, tranziția sau arcul selectat |
| Arcul nu arată de unde pleacă | Nodul de start e încercuit, o linie punctată urmărește mouse-ul, `Esc` anulează |
| Arcele invalide sunt ignorate în tăcere | Un arc poziție–poziție primește un mesaj explicit |
| Jetoane doar prin dialog | `+` / `-` pe poziția selectată |
| Explore fără indicii vizuale | Tranzițiile validate au contur verde, marcajul curent apare în bara de indicii |
| Modele salvate în folderul MATLAB | Modele salvate în `Documents/PetriNets` (cu demo-urile copiate la prima pornire) |

### Scurtături (modul Desenare)

| Tastă | Acțiune | Tastă | Acțiune |
|---|---|---|---|
| `V` | selectare | `R` | rotește tranziția |
| `P` | poziție | `Del` | șterge |
| `T` | tranziție | `+` / `-` | adaugă / scoate jeton |
| `A` | arc | `Esc` | anulează arcul |
| `E` | editare | `Ctrl/Cmd+Z` | undo |
| `J` | jeton | `Ctrl+Y` sau `Ctrl/Cmd+Shift+Z` | redo |

## Fișiere

| Fișier | Rol |
|---|---|
| `PNTui.m` | interfața nouă (tema, iconițe, Undo/Redo, scurtături, traduceri) |
| `pntool.m` | lansator nou: pregătește PNTui, pornește toolbox-ul original, aplică interfața |

## Instalare

Cerințe: MATLAB (testat pe R2026a, macOS) și Petri Net Toolbox 2.4 instalat.

1. Descarcă și instalează Petri Net Toolbox de pe [pntool.ac.tuiasi.ro](https://www.pntool.ac.tuiasi.ro/).
2. Fă o copie de rezervă a folderului `petrinet2.4`.
3. În folderul `petrinet2.4`, redenumește `pntool.p` în `pntool_core.p`.
4. Copiază `PNTui.m` și `pntool.m` din acest depozit în `petrinet2.4`.
5. *(opțional)* În `PNTconfig.txt`, schimbă linia `Background` pentru fundalul deschis:
   ```text
   Background=[0.965 0.973 0.984];
   ```
6. În MATLAB rulează:
   ```matlab
   rehash toolboxcache
   pntool
   ```

Interfața clasică rămâne disponibilă oricând cu `pntool_core`.

### Dezinstalare

Șterge `pntool.m` și `PNTui.m`, apoi redenumește `pntool_core.p` înapoi în `pntool.p`.

## Limite cunoscute

- Dialogurile interne ale toolbox-ului (Edit Place, Edit Transition etc.) rămân în engleză.
- Undo/Redo funcționează doar în modul Desenare și poate reseta zoom-ul.
- Rotirea reîncarcă modelul din instantaneu (circa 0,4 s), pentru că toolbox-ul nu redesenează arcele la rotire.
- Testat doar pe macOS. Codul folosește funcții MATLAB comune, dar nu a fost rulat încă pe Windows sau Linux.

## Credite și licență

**Petri Net Toolbox for MATLAB** © 2001–2016 PNTool Team, Universitatea Tehnică „Gheorghe Asachi” din Iași.
Toate drepturile asupra toolbox-ului aparțin autorilor lui. Proiectul de față este un redesign neoficial,
realizat în scop educațional, și nu este afiliat cu autorii toolbox-ului.

Fișierele din acest depozit (`PNTui.m`, `pntool.m`) sunt scrise de mine și pot fi folosite doar împreună cu
o copie a toolbox-ului obținută legal.
