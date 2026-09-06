---@diagnostic disable: undefined-global

local quiz_total = 0
local quiz_number = 0
local options = {
  primary_color = "#28c76f",
  secondary_color = "#7367f0",
  question_background = nil,
  answer_background = nil,
  question_foreground = nil,
  answer_foreground = nil,
  answer_style = "cards",
  show_progress = true,
}

local function has_class(element, class_name)
  for _, current_class in ipairs(element.classes) do
    if current_class == class_name then
      return true
    end
  end
  return false
end

local function metadata_string(key)
  local value = quarto.metadata.get("quiz." .. key)
  if value == nil then
    return nil
  end

  local result = pandoc.utils.stringify(value)
  if result == "" then
    return nil
  end
  return result
end

local function metadata_boolean(key, default)
  local value = quarto.metadata.get("quiz." .. key)
  if value == nil then
    return default
  end
  if type(value) == "boolean" then
    return value
  end

  local result = pandoc.utils.stringify(value):lower()
  if result == "true" or result == "yes" or result == "1" then
    return true
  end
  if result == "false" or result == "no" or result == "0" then
    return false
  end

  error(string.format(
    "[quiz] The ‘quiz.%s’ option must be true or false (received: %s).",
    key,
    result
  ))
end

local function safe_css_value(key, value)
  if value == nil then
    return nil
  end
  if value:find("[;{}]") then
    error(string.format(
      "[quiz] The ‘quiz.%s’ option contains a forbidden CSS character (;, {, or }).",
      key
    ))
  end
  return value
end

local function read_options()
  options.primary_color = safe_css_value(
    "primary-color",
    metadata_string("primary-color") or options.primary_color
  )
  options.secondary_color = safe_css_value(
    "secondary-color",
    metadata_string("secondary-color") or options.secondary_color
  )
  options.question_background = safe_css_value(
    "question-background",
    metadata_string("question-background")
  )
  options.answer_background = safe_css_value(
    "answer-background",
    metadata_string("answer-background")
  )
  options.question_foreground = safe_css_value(
    "question-foreground",
    metadata_string("question-foreground")
  )
  options.answer_foreground = safe_css_value(
    "answer-foreground",
    metadata_string("answer-foreground")
  )
  options.answer_style = metadata_string("answer-style") or options.answer_style
  options.show_progress = metadata_boolean("show-progress", options.show_progress)

  if options.answer_style ~= "cards" and options.answer_style ~= "plain" then
    error(string.format(
      "[quiz] The ‘quiz.answer-style’ option must be ‘cards’ or ‘plain’ (received: %s).",
      options.answer_style
    ))
  end
end

local function is_theme_background(value)
  return value == nil or value == "theme" or value == "inherit"
end

local function add_css_variable(styles, name, value)
  if not is_theme_background(value) then
    table.insert(styles, string.format("%s: %s", name, value))
  end
end

local function slide_attributes(kind, number, answer_number, answer_total)
  local styles = {
    string.format("--quiz-primary-color: %s", options.primary_color),
    string.format("--quiz-secondary-color: %s", options.secondary_color),
  }
  local attributes = {
    ["data-quiz-kind"] = kind,
    ["data-quiz-number"] = tostring(number),
  }

  if kind == "answer" then
    attributes["data-quiz-answer-number"] = tostring(answer_number)
    attributes["data-quiz-answer-total"] = tostring(answer_total)
  end

  if kind == "question" then
    add_css_variable(styles, "--quiz-slide-background", options.question_background)
    add_css_variable(styles, "--quiz-slide-foreground", options.question_foreground)
    if not is_theme_background(options.question_background) then
      attributes["data-background-color"] = options.question_background
    end
  else
    add_css_variable(styles, "--quiz-slide-background", options.answer_background)
    add_css_variable(styles, "--quiz-slide-foreground", options.answer_foreground)
    if not is_theme_background(options.answer_background) then
      attributes["data-background-color"] = options.answer_background
    end
  end

  attributes.style = table.concat(styles, "; ")
  return attributes
end

local function progress_block(number)
  if not options.show_progress then
    return nil
  end

  return pandoc.Div(
    {
      pandoc.Plain({
        pandoc.Str("Question"),
        pandoc.Space(),
        pandoc.Str(tostring(number)),
        pandoc.Space(),
        pandoc.Str("/"),
        pandoc.Space(),
        pandoc.Str(tostring(quiz_total)),
      }),
    },
    pandoc.Attr("", { "quiz-progress" }, {
      ["aria-label"] = string.format("Question %d of %d", number, quiz_total),
    })
  )
end

local function demote_slide_headers(blocks)
  local container = pandoc.Div(blocks)
  local transformed = container:walk({
    Header = function(header)
      if header.level < 3 then
        header.level = 3
      end
      return header
    end,
  })
  return transformed.content
end

local function wrap_choices(blocks)
  local wrapped = pandoc.Blocks({})
  local choices_found = false

  for _, block in ipairs(blocks) do
    if not choices_found and (block.t == "BulletList" or block.t == "OrderedList") then
      wrapped:insert(pandoc.Div({ block }, pandoc.Attr("", { "quiz-choices" })))
      choices_found = true
    else
      wrapped:insert(block)
    end
  end

  return wrapped
end

local function nested_quiz_parts(div)
  local questions = {}
  local answers = {}
  local unexpected = {}

  for _, block in ipairs(div.content) do
    if block.t == "Div" and has_class(block, "question") then
      table.insert(questions, block)
    elseif block.t == "Div" and has_class(block, "answer") then
      table.insert(answers, block)
    else
      table.insert(unexpected, block)
    end
  end

  return questions, answers, unexpected, "nested"
end

local function flat_quiz_parts(div)
  local question_blocks = pandoc.Blocks({})
  local answer_sections = {}
  local unexpected = {}
  local section = nil

  for _, block in ipairs(div.content) do
    if block.t == "Header" and block.level == 2 then
      if section == nil then
        section = "question"
      else
        section = "answer"
        table.insert(answer_sections, pandoc.Blocks({}))
      end
    end

    if section == "question" then
      question_blocks:insert(block)
    elseif section == "answer" then
      table.insert(answer_sections[#answer_sections], block)
    else
      table.insert(unexpected, block)
    end
  end

  local questions = {}
  local answers = {}
  if #question_blocks > 0 then
    table.insert(questions, pandoc.Div(question_blocks))
  end
  for _, answer_blocks in ipairs(answer_sections) do
    table.insert(answers, pandoc.Div(answer_blocks))
  end

  return questions, answers, unexpected, "flat"
end

local function direct_quiz_parts(div)
  for _, block in ipairs(div.content) do
    if block.t == "Div" and (has_class(block, "question") or has_class(block, "answer")) then
      return nested_quiz_parts(div)
    end
  end
  return flat_quiz_parts(div)
end

local function contains_nested_answer(question)
  local found = false
  question:walk({
    Div = function(div)
      if div ~= question and has_class(div, "answer") then
        found = true
      end
    end,
  })
  return found
end

local function validate_quizzes(doc)
  local errors = {}
  local current = 0

  doc:walk({
    Div = function(div)
      if not has_class(div, "quiz") then
        return
      end

      current = current + 1
      local questions, answers, unexpected, syntax = direct_quiz_parts(div)

      if syntax == "flat" then
        if #questions == 0 then
          table.insert(errors, string.format(
            "Quiz %d: missing question. Start the quiz with a level-2 heading (## Question text).",
            current
          ))
        end
        if #answers == 0 then
          table.insert(errors, string.format(
            "Quiz %d: missing answer. Add a second level-2 heading (## Answer: ...).",
            current
          ))
        end
        if #unexpected > 0 then
          table.insert(errors, string.format(
            "Quiz %d: %d block(s) appear before the question heading. The first content in .quiz must be a level-2 heading.",
            current,
            #unexpected
          ))
        end
        return
      end

      if #questions == 0 then
        table.insert(errors, string.format(
          "Quiz %d: missing .question block.",
          current
        ))
      elseif #questions > 1 then
        table.insert(errors, string.format(
          "Quiz %d: multiple .question blocks were found; exactly one is required.",
          current
        ))
      end

      if #answers == 0 then
        local hint = ""
        if #questions == 1 and contains_nested_answer(questions[1]) then
          hint = " Close the .question block with ::: before opening the .answer block."
        end
        table.insert(errors, string.format(
          "Quiz %d: missing .answer block.%s",
          current,
          hint
        ))
      end

      if #unexpected > 0 then
        table.insert(errors, string.format(
          "Quiz %d: all content must be placed inside .question or .answer (%d block(s) found outside these containers).",
          current,
          #unexpected
        ))
      end
    end,
  })

  if #errors > 0 then
    error("[quiz] Invalid quiz structure:\n- " .. table.concat(errors, "\n- "))
  end
end

local function count_quizzes(doc)
  quiz_total = 0
  doc:walk({
    Div = function(div)
      if has_class(div, "quiz") then
        quiz_total = quiz_total + 1
      end
    end,
  })
end

local function add_correct_choice_fragments(blocks)
  local container = pandoc.Div(blocks)
  local transformed = container:walk({
    Span = function(span)
      if not has_class(span, "correct") then
        return nil
      end

      local marker = pandoc.Span(
        { pandoc.Str("✓") },
        pandoc.Attr("", { "fragment", "fade-in", "quiz-correct-marker" }, {
          ["aria-label"] = "Correct answer",
        })
      )
      return { span, marker }
    end,
  })
  return transformed.content
end

local function make_slide(kind, number, blocks, answer_number, answer_total)
  local is_question = kind == "question"
  local label = is_question and "Question" or "Answer"
  local identifier = "quiz-" .. kind .. "-" .. tostring(number)
  local title = {
    pandoc.Str(label),
    pandoc.Space(),
    pandoc.Str(tostring(number)),
  }

  if not is_question then
    identifier = identifier .. "-" .. tostring(answer_number)
    if answer_total > 1 then
      table.insert(title, pandoc.Space())
      table.insert(title, pandoc.Str("·"))
      table.insert(title, pandoc.Space())
      table.insert(title, pandoc.Str(string.format("%d/%d", answer_number, answer_total)))
    end
  end
  local classes = {
    "quiz-slide",
    is_question and "quiz-question-slide" or "quiz-answer-slide",
  }
  local content_classes = {
    "quiz-slide-content",
    is_question and "quiz-question-content" or "quiz-answer-content",
  }

  if not is_question then
    table.insert(content_classes, "quiz-answer-style-" .. options.answer_style)
  end

  local slide = pandoc.Blocks({
    pandoc.Header(
      2,
      title,
      pandoc.Attr(identifier, classes, slide_attributes(kind, number, answer_number, answer_total))
    ),
  })

  local progress = progress_block(number)
  if progress then
    slide:insert(progress)
  end


  local prepared_blocks = demote_slide_headers(blocks)
  if is_question then
    prepared_blocks = add_correct_choice_fragments(prepared_blocks)
    prepared_blocks = wrap_choices(prepared_blocks)
  end
  slide:insert(pandoc.Div(prepared_blocks, pandoc.Attr("", content_classes)))

  return slide
end

local function render_quiz(div)
  if not has_class(div, "quiz") then
    return nil
  end

  quiz_number = quiz_number + 1
  local questions, answers = direct_quiz_parts(div)
  local output = pandoc.Blocks({})
  output:extend(make_slide("question", quiz_number, questions[1].content))
  for answer_number, answer in ipairs(answers) do
    output:extend(make_slide(
      "answer",
      quiz_number,
      answer.content,
      answer_number,
      #answers
    ))
  end
  return output
end

function Pandoc(doc)
  count_quizzes(doc)
  if quiz_total == 0 then
    return doc
  end

  if FORMAT ~= "revealjs" then
    error(string.format(
      "[quiz] This extension generates Reveal.js slides and cannot be used with the ‘%s’ format.",
      FORMAT
    ))
  end

  read_options()
  validate_quizzes(doc)
  quiz_number = 0

  quarto.doc.add_html_dependency({
    name = "quarto-quiz",
    version = "0.1.0",
    stylesheets = { "quiz.css" },
  })

  return doc:walk({ Div = render_quiz })
end
