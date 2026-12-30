# Changelog

## v2.1.0 (build 2026123001)

- Add MS in both modes to replace the stored value while preserving the calculation and result precision. Scientific MS evaluates complete drafts in the selected angle unit and keeps memory on errors.
- Support C, S and R on the focused Basic display for clearing, storing and recalling. Include the shortcuts in the English and Finnish keyboard instructions.
- Fit five memory controls on one row when space permits and wrap the controls and instructions in narrow blocks. Document Esc and keyboard access to memory in Scientific mode.

Local tests on Moodle 5.1.8, 5.2.6 and 5.3.2 passed all 200 PHPUnit assertions and 591 Behat scenarios per version. A focus contrast check on Moodle 5.3.2 passed on retry after a timeout waiting for a color transition. Browser checks used Chrome for Testing with PostgreSQL 17.

## v2.0.0 (build 2026121701)

- Require Moodle 5.0 and cover Moodle 5.0–5.3 in CI. Moodle 4.x support ends with this release.
- Improve keyboard, caret, selection, clipboard and memory behavior in both modes. Physical Delete follows text-field behavior, and Scientific CE preserves an unfinished function or group prefix when clearing its operand.
- Allow the Basic sign control to start a negative right operand.
- In Scientific mode, start typed functions from Clear or a completed result. Square root, square and reciprocal support operand-first entry and select an editable placeholder when an operand is missing. Malformed grouping stays editable inside the unary expression and is rejected on evaluation.
- Retain calculation precision when reusing results and generating Scientific percentage expressions. Improve percentage scaling, exponent handling, trigonometry, powers and error recovery.
- Improve calculator labels, keyboard focus, live feedback, history semantics, contrast and narrow layouts. Add a visible DEG/RAD selection indicator and update the English and Finnish instructions and announcements.
- Expand regression coverage for number handling, rendering, accessibility and Moodle page integration. Run PHPUnit and provision the Finnish core language pack for Behat in each CI job.

Hosted quality checks and PHPUnit passed on Moodle 5.0, 5.1, 5.2 and 5.3. All four jobs passed the complete Behat suite on the first attempt, with 578 scenarios and 7,724 steps per job. [Hosted CI results](https://github.com/tonijoki/moodle-block_course_calculator/actions/runs/50138973582)

All seven manual functional checks passed. Windows 11 Narrator smoke checks passed for input labels, button names, results, errors, DEG/RAD pressed states and history announcements. Functional testing in Safe Exam Browser passed. Scientific digit-entry speech and announcement verbosity remain follow-up items. Combined SEB and screen-reader testing remains unverified. Extended assistive-technology and physical-device testing are deferred.

### Percentage behavior

- **Basic.** With no pending operator, **%** now divides the entry by 100. For example, `50 %` gives `0.5`. Typing a digit after a standalone percentage starts a new entry. Pending addition and subtraction still use the left operand as the percentage base, so `200 + 10 % =` gives `220` and `200 - 10 % =` gives `180`.
- **Scientific.** A complete parenthesized operand following `+`, `-`, `*` or `/` now follows the same rule as a trailing number. For addition and subtraction, the expression to the left of the operator supplies the percentage base. For multiplication and division, **%** divides the trailing operand by 100. For example, `200+10` and `200+(5+5)` both give `220` after **%** and Equals. Likewise, `200*(10)` gives `20`, and `200/(10)` gives `2000`.
- **Scientific limits.** When the whole expression is grouped, **%** divides its value by 100, so `(200+10)` gives `2.1`. A trailing function call, power or factorial also uses the whole-expression rule unless the complete trailing operand is grouped. For example, `200+sqrt(100)` gives `2.1`, while `200+(sqrt(100))` gives `220`. If scaling would introduce division by zero or overflow, the calculator keeps the draft and reports the error.

## v1.0.8

- Allow the block on all Moodle page formats that support blocks, matching the legacy calculator's placement options.

## v1.0.7

- Fix pasted expression handling and add a visible power button in scientific mode.
- Preserve small nonzero answers, support exponent notation, and correct power,
  unary-minus, keyboard-entry, overflow and tangent edge cases.
- Announce results and errors to assistive technology, associate errors with the
  input, and use semantic lists and named control groups.
- Add Finnish translations, improve focus visibility and reduce-motion support,
  and increase contrast for muted and error text.
- Add Behat coverage for calculations, accessibility, Moodle page integration
  and the legacy calculator protection workflow.
