# Course Calculator for Moodle

Course Calculator adds a Basic or Scientific calculator to a Moodle course or activity page. Learners can calculate with the keyboard or mouse, store and recall values, and review the last five calculations.

Course Calculator **v2.0.0**, build `2026121701`, supports Moodle **5.0–5.3**. Moodle 4.x sites can use the earlier v1.0.8 release where compatible, or upgrade Moodle before installing v2.0.0.

## Install and configure

As a site administrator, open **Site administration → Plugins → Install plugins**, upload the plugin ZIP and follow Moodle’s installation prompts. Turn editing on for the course or activity page and add the **Course Calculator** block. Open the block settings to choose **Basic** or **Scientific**. Each block has its own mode, memory and history.

**Basic** evaluates arithmetic in entry order. **Scientific** evaluates expressions with functions such as roots, powers, logarithms and trigonometry. Scientific percentage behavior depends on how the expression is written. [Percentage details](CHANGELOG.md#percentage-behavior)

## Memory and keyboard shortcuts

Both modes have the same five memory controls. **MS** stores the displayed value and replaces the previous memory value. **MR** recalls it.
**M+** and **M−** add or subtract the displayed value, starting from zero when memory is empty.
**MC** clears memory. **C** and **Escape** clear the calculation and keep memory.

In Scientific mode, MS, M+ and M− evaluate a complete expression using the selected angle unit.
An incomplete or invalid expression leaves memory intact. MR inserts the stored value at the caret or
replaces the selection. After Clear or Equals, MR starts a new expression. For example, store `9`,
clear the display, type `sqrt(`, press MR and finish with `)` and Enter to get `3`.

With the Basic display focused, press **S** to store, **R** to recall or **C** to clear.
Uppercase and lowercase letters work. Use **Tab** to move between controls and **Enter** or
**Space** to activate a focused button. The shortcuts apply only to the focused calculator.

In Scientific mode, letters enter functions such as `cos`, `sin` and `sqrt`. Press **Esc** to clear
and use **Tab** or **Shift+Tab** to reach the memory controls.

## Use the calculator in a quiz

1. Add the block to the quiz activity page.
2. In the quiz, open **More → Edit settings → Appearance**.
3. Set **Show blocks during quiz attempts** to **Yes**, then save.

Try a practice attempt using the same quiz settings and theme as your students. For Safe Exam Browser (SEB), also check that the deployed SEB configuration allows access to your Moodle site.

### Decimal compatibility

Both modes accept decimal points and commas as input.
Results use a decimal point in all languages, and copied
results omit grouping spaces.

This reduces decimal separator compatibility issues in
Moodle quizzes. Some question types, including STACK,
and Immediate feedback validation may require a specific
decimal separator.

## Verification

Hosted CI passed on Moodle 5.0–5.3. All seven manual functional checks passed, along with Windows 11 Narrator and functional SEB smoke checks. Scientific digit-entry speech and announcement verbosity remain follow-up items. Combined SEB and screen-reader testing remains unverified. Extended assistive-technology and physical-device testing are deferred. [Hosted CI results](https://github.com/tonijoki/moodle-block_course_calculator/actions/runs/50138973582)

[Changelog](CHANGELOG.md) · [Development and testing](docs/development.md) · [GNU GPL v3 or later](LICENSE)
