# Quarto `quiz` extension

This extension transforms each `.quiz` block in a Reveal.js presentation into one question slide followed by one or more answer slides.

## Installation

### Local installation

Copy the complete `_extensions/quiz` directory into the root of your Quarto project. Keep the directory structure unchanged:

```text
your-project/
├── _extensions/
│   └── quiz/
│       ├── _extension.yml
│       ├── quiz.lua
│       └── quiz.css
├── _quarto.yml
└── presentation.qmd
```

Enable the extension and the Reveal.js format in `_quarto.yml`:

```yaml
format:
  revealjs:
    theme: default

filters:
  - quiz
```

No JavaScript, npm package, server, or database is required. Python, R, or Julia is only required when the presentation contains executable cells for that language.

### Installation from a published repository

When the extension is hosted in a Quarto-compatible GitHub repository, install it from the root of your project with:

```bash
quarto add ORGANIZATION/REPOSITORY
```

Replace `ORGANIZATION/REPOSITORY` with the repository path. Quarto downloads the extension into `_extensions`; then confirm that the filter is enabled with `filters: [quiz]` in `_quarto.yml`.

## Usage

The project already loads the extension in `_quarto.yml`:

```yaml
format: revealjs
filters:
  - quiz
```

Write the question and all answer sections inside a single `.quiz` block. The first level-2 heading starts the question. Every subsequent level-2 heading starts a new answer slide.

````markdown
::: {.quiz}

## Which country produces the most coffee?

- [Brazil]{.correct}
- Vietnam
- Colombia
- Ethiopia

## Answer: Brazil

Brazil is the world’s largest coffee producer.

## What do the data show?

```{python}
#| echo: false
plot_coffee_production(data)
```

## How was this calculated?

We grouped the observations by country and summed annual production.

:::
````

This example creates four consecutive slides: one question slide and three answer slides. With multiple answer slides, their generated labels are `Answer 1 · 1/3`, `Answer 1 · 2/3`, and `Answer 1 · 3/3`.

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

## Rendering

```bash
quarto render
```
