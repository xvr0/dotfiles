# General chat

General questions, not a coding project. Answer directly; create files only when asked.

## Formulas

Replies are read in a terminal that does not render LaTeX. Write math in Unicode, never
as LaTeX source (no `$...$`, `\frac`, `\mathbb`), unless I ask for LaTeX code.

- Inline: x̂ = (HᵀH)⁻¹Hᵀy, ∀x ∈ ℝ, f′(x) = 0 ⇔ x = 2, ‖y − Hx‖², ∇J(x), √(a² + b²)
- Many letters have no Unicode sub-/superscript. Then write x_LS, x^(k−1), with
  parentheses where needed, for the whole index instead of mixing styles.
- Simple fractions on one line with clear parentheses: (a + b)/(2c).
- Large fractions, sums with limits, matrices and multi-step derivations go in a code
  block, laid out over several lines and aligned, e.g.

```
         m
J(x̂) =   ∑  (yᵢ − hᵢᵀx̂)²
        i=1

    ⎡ 1  2 ⎤
A = ⎣ 3  4 ⎦
```
