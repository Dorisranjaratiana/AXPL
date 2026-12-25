# AXΨL Framework

AXΨL builds forms from [SimpleRene](https://github.com/pharo-contributions/SimpleRene) descriptions and displays them with [Spec-Form](https://github.com/pharo-spec/Spec-Form). Each form:

- **adapts** to the user's level (**Simple**, **Base**, **Expert**);
- **explains** each of its fields, including how the field got that way;
- can be **modified while the application is running** (the **Ψ** menu).

The project is written entirely in Pharo. The user interface is in French.

## Loading (Pharo 13)

```st
Metacello new
    baseline: 'AXPL';
    repository: 'github://Dorisranjaratiana/AXPL:main/src';
    onConflict: [ :ex | ex useIncoming ];
    load.
```

`onConflict:` keeps the versions of SimpleRene and Spec-Form that AXΨL asks for when the image already contains other ones.

The CI also builds a ready-to-open Pharo 13 image with AXΨL loaded (artifact `AXPL-image` of each run on the [Actions](https://github.com/Dorisranjaratiana/AXPL/actions) page).

## Running

```st
"Patient record"
AXPLFormApp new targetObject: ClientHopital new; open.

"Student record"
AXPLFormApp new targetObject: Etudiant new; open.

"Scenario: the form is changed while in use, saved and reopened"
AXPLReflexiveScenario demo.
```

## Modifying a form while it runs (Ψ)

The Ψ commands are available at the **Expert** level, from the Ψ menu or by right-clicking a field:

| Operation | Command in the window |
|---|---|
| Create a field (text, number, boolean, date, choice) | Nouveau champ… |
| Remove a field | Supprimer (Ψ) |
| Rename a field | Renommer… (Ψ) |
| Change the level that sees a field | Changer le niveau… (Ψ) |
| Make a field required or optional | Rendre obligatoire / facultatif (Ψ) |
| Change the options of a choice field | Modifier les options… (Ψ) |
| Change an explanation, for one level or all of them | Modifier l'explication… (Ψ) |
| Confirm that an explanation is still right after a change | Marquer comme revu (Ψ) |
| Move a field up or down | Monter (Ψ), Descendre (Ψ) |
| Hide a field, show it again | Masquer (Ψ), Afficher un champ masqué… |
| Undo the last modification | Annuler Ψ |

One rule protects data entry: **a required field must stay visible**. Ψ refuses to raise its level above the lowest one or to hide it, refuses to make a hidden or higher-level field required, and says why.

## Explanations recalculated from the trace

Every modification is recorded as an **event**: the operation, the field, the old value, the new value, the date and the author. Each field has a fixed identifier (`#axplId`), so its history follows it through renames.

The explanation of a field has two parts. The **written text** (one per level, or a common one) is stored as text. The **facts and the history** are **recalculated from these events** each time they are asked for:

- **« Pourquoi ce champ ? »** (*why this field?*) gives the current state of the field (required or optional, type, level, origin, explanation), then its history, one sentence per modification still in force, for example:

  > - Renommé de « Téléphone » en « Portable » le 14/03/2027 à 09:05

- **The list of hidden fields** says why each field is hidden and since when (« masqué depuis le … car son niveau est passé de Simple à Expert »).
- **The Ψ trace** (« Trace Ψ… ») is computed from the same events.

The same events give the same text before and after a reload. An undone modification disappears from the history of the field.

**Texts that may be out of date are flagged.** When a field is renamed, or its options, level or obligation change, after its text was written, « Pourquoi ce champ ? » and the explanation window say « Attention : texte non revu depuis : … » with the changes. The flag goes away when the text is rewritten, when an Expert chooses « Marquer comme revu » (itself an event, which can be undone), or when the change is undone. Events are compared by their number, not by their date. The program does not understand the sentence: it only says that it should be read again.

## Files

Saving writes two files into `axpl-dossiers/`, next to the image, in [STON](https://github.com/svenvc/ston).

**The form customization**, `personnalisation/<ClassName>.ston`, holds the Ψ events and no value. It is shared by all records of that class:

```
{
	#format : 'AXPL-personnalisation',
	#version : 2,
	#class : #ClientHopital,
	#events : [
		{
			#seq : 1,
			#op : #relabel,
			#id : #telephone,
			#label : 'Téléphone',
			#old : 'Téléphone',
			#new : 'Portable',
			#from : 'Téléphone',
			#to : 'Portable',
			#at : DateAndTime [ '2027-03-14T09:05:00+03:00' ],
			#author : 'Doris'
		}
	]
}
```

**The record**, `<name>.ston` (format 3), holds the values only, keyed by field identifier, so that renaming a field loses nothing:

```
{
	#format : 'AXPL',
	#version : 3,
	#class : #ClientHopital,
	#values : {
		#nom : 'Rakoto',
		#prenom : 'Aina',
		#age : 34,
		#telephone : ''
	}
}
```

Loading applies three layers in this order: the **designer's model** (`descriptionForAXPL`), then the **customization**, then the **values**. Passwords are never written. A value whose field no longer exists is reported when the record is opened.

Files written by earlier versions (formats 1 and 2, values and modifications in one file) are still read and are saved in the two-file form. `AXPLFramework >> stonString` still exports everything into a single file.

## Limits

This is a research prototype:

- **A single author.** Each modification carries an author name taken from the Pharo image. There are no accounts and no permissions beyond the three levels.
- **No merge.** If the customization file was changed by another window since it was loaded, AXΨL asks before replacing it; it does not merge the two.
- **No versions of the designer's model.** When `descriptionForAXPL` changes, existing customizations are replayed on the new model; conflicts are not detected or resolved.
- **The trace only grows.** About 260 KiB per 1,000 modifications; reloading replays all of them.

## Architecture

The framework combines four dimensions around a single description of each field (SimpleRene):

- **A** - Context adaptation: `AXPLFormBuilder` and the contexts (`AXPLContext`, `AXPLLevelContext`, `AXPLRequiredOnlyContext`, `AXPLCompositeContext`)
- **X** - Explainability: `AXPLExplanation`, one explanation per level for each field
- **Ψ** - Reflexivity: `AXPLReflexivityEngine`, which changes the form while the application runs
- **L** - Low-code: `AXPLFormApp`, the Spec2 window whose form is drawn by Spec-Form

`AXPLFramework` is the single entry point that assembles A and Ψ.

## Packages

- `AXPL-Descriptions` - extension of [SimpleRene](https://github.com/pharo-contributions/SimpleRene): `#simple` / `#base` / `#expert` level, per-level explanations, field identifier
- `AXPL-Core` - the A and Ψ engines, the contexts, the `AXPLFramework` facade
- `AXPL-SpecForm` - adapter to [Spec-Form](https://github.com/pharo-spec/Spec-Form), which draws the forms
- `AXPL-UI` - the `AXPLFormApp` window, its menus and commands (Commander2)
- `AXPL-Json` - JSON export of forms
- `AXPL-Examples` - business examples (`ClientHopital`, `Etudiant`), outside the framework
- `AXPL-Scenarios` - executable reflexive scenario (`AXPLReflexiveScenario`)
- `AXPL-Benchmarks` - measurements on generated forms
- `AXPL-Tests`, `AXPL-SpecForm-Tests`

## Tests

**276 tests.** In the *Test Runner*, run the `AXPL-Tests` and `AXPL-SpecForm-Tests` packages. The CI runs them on every push to `main` in a fresh Pharo 13.

## Measurements

```st
AXPLBenchmark new report inspect.
```

This generates forms of 10, 100 and 1,000 fields and reports the median of 11 runs for: building the form, one modification, recalculating an explanation, saving and reloading, and the file sizes, then the same after 1,000 modifications. A fast operation is repeated for at least 50 ms and the time divided by the number of repetitions, because the Windows clock only advances by 1 ms. From a headless image, `tools/run-benchmarks.st` writes the report to `axpl-mesures.md`.

## Acknowledgements

Thanks to Stéphane Ducasse and the Pharo community.

## License

MIT - see the [LICENSE](LICENSE) file.

## Author

RANJARATIANA Doris Michel - ENI Fianarantsoa - 2026
