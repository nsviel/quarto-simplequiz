# Simple Quiz for Quarto

Turn a `.quiz` block in a Reveal.js presentation into a question slide followed by one or more answer slides. Requires Quarto 1.4 or later as declared by the extension.

Install the extension in your Quarto project.

```sh
quarto add nsviel/quarto-simplequiz
```

Add the `quiz` filter to your document and write a quiz as shown below. The first level-two heading starts the question. Each following level-two heading starts an answer slide. Mark the correct choice with `.correct` to reveal its highlight on the next step.

````markdown
---
format: revealjs
filters:
  - quiz
---

::: {.quiz}
## Which measure is most resistant to outliers?

- Mean
- [Median]{.correct}
- Range

## Answer

The median depends on rank.
:::
````

See [index.qmd](index.qmd) for the full demonstration. Run `quarto render index.qmd` from this repository to view it locally.

## Quiz behavior

Mark the correct choice with `[choice]{.correct}`. The extension automatically adds a Reveal.js fragment to that choice: all cards remain visible initially, then the correct card is highlighted and receives a ✓ when you advance once. If no choice has `.correct`, the question slide has no answer-reveal fragment.

The extension converts internal level-2 headings to level 3 so they remain inside their generated slides. The first bulleted or numbered list in the question is automatically displayed as a set of choice cards.

Any content supported by Quarto can be used in the quiz: Markdown, images, tables, equations, Reveal.js fragments, Python/R/Julia cells, generated plots, columns, and other Quarto components. When nesting fenced Divs such as `.columns`, use a longer fence for the outer `.quiz` block.

The previous `.question` and `.answer` nested-block syntax remains supported for backward compatibility. Multiple `.answer` blocks generate multiple answer slides as well.

## Customization

Global options can be placed in `_quarto.yml` or in a document’s YAML header:

```yaml
quiz:
  primary-color: "#28c76f"
  secondary-color: "#7367f0"
  question-background: theme
  answer-background: theme
  answer-style: cards
  show-progress: true
```

Available options:

- `primary-color`: accent color for answers;
- `secondary-color`: accent color for questions and choices;
- `question-background`, `answer-background`: Reveal.js background color, or `theme`/`inherit` to keep the current theme;
- `question-foreground`, `answer-foreground`: text color, useful when forcing a light or dark background;
- `answer-style`: `cards` for a highlighted panel or `plain` for unboxed content;
- `show-progress`: shows or hides `Question n / total`.

To reduce the font size across the entire presentation, use Quarto’s native Reveal.js option:

```yaml
format:
  revealjs:
    theme: default
    smaller: true
```

When no background or foreground color is specified, the extension inherits the Reveal.js theme variables and therefore works with both light and dark themes. Additional defaults are defined as `--quiz-*` CSS custom properties in `_extensions/quiz/quiz.css` and can be overridden in a custom stylesheet.

## Structure validation

Each `.quiz` must contain:

1. a level-2 heading for the question;
2. the question content and choices;
3. at least one additional level-2 heading for an answer slide;
4. the answer explanation or optional computed content.

Any additional level-2 heading creates another answer slide. Rendering stops with a clear error when the question or first answer heading is missing, or when content appears before the question heading.

## License

The original extension code is distributed under the [MIT license](LICENSE). The rendered demonstration includes Quarto resources and [Reveal.js](https://github.com/hakimel/reveal.js), distributed under their respective upstream terms. Third-party libraries and fonts retain their own licenses. The bundled Reveal.js fonts include notices for [League Gothic](index_files/libs/revealjs/dist/theme/fonts/league-gothic/LICENSE) and [Source Sans Pro](index_files/libs/revealjs/dist/theme/fonts/source-sans-pro/LICENSE).
