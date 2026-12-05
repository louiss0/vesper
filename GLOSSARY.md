# Nocterm Form Components

Reusable state-owned terminal field components and forms that emit label-keyed submission maps.

## Language

**Field component**:
A standalone class that presents one prompt/control, owns its editing and answer state, and exposes its current value.

**Label**:
The unique string that identifies a field component within a form, appears as the component's default visible label, and becomes its key in the submission map.

**Single form**:
A form that presents all of its field components together in one unpaginated body.

**Paginated form**:
A form that presents a fixed sequence of pages one at a time while retaining the state of fields on inactive pages.

**Page**:
One screen in a paginated form, grouping the field components presented together.

**Submission map**:
The fixed label-keyed map emitted when Submit is activated. The consuming application validates and acts on it.

**Consuming application**:
The application embedding the form. It receives the submission map and owns validation, side effects, and acceptance or rejection behavior.

**Option**:
A possible answer in a choice field. It has a label shown to the user and an app-provided value that identifies the choice.

**Single choice**:
A field where at most one option can be selected.

**Multiple choice**:
A field where any number of options can be selected. Its answer preserves the order in which the user selected those options.

**Structural theme**:
The fixed arrangement of a paginated form's header, page body, progress metadata, and bottom pagination actions. A structural theme carries no color palette or color-theme selection.

**Width state**:
The horizontal extent chosen for a paginated form: compact, wide, or full, meaning 60%, 80%, or 100% of the available screen width.

**Ambient color theme**:
The terminal-wide color palette (`TuiThemeData`) supplied by the consuming application. Structural themes reference its semantic color roles but carry no palette of their own.

**Certified ambient color theme**:
An ambient color theme defined by this project that satisfies the project's contrast, color-vision, licensing, and visual-distinctness expectations.

**Compatibility ambient color theme**:
An ambient color theme inherited unchanged from Nocterm's built-in themes. It may be documented as a selectable option without being governed by the certified ambient color theme expectations.

**Canvas**:
The unpainted terminal area beneath a paginated form's structural elements. A structural theme never fills the canvas itself; elements drawn on it use the `background`/`onBackground` roles.

**Semantic color role**:
A named color on the ambient color theme (`TuiThemeData`) that a structural theme applies to a structural region or metadata element — for example `surface` for a filled panel, `outline` for a separator, or `primary`/`onPrimary` as a paired foreground/background for a filled accent region. Structural themes choose where roles are used; the ambient color theme decides what each role looks like.
