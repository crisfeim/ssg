// ── PlayButton ────────────────────────────────────────────────────────────

const PlayButton = () => {
  const { svg, path } = van.tags("http://www.w3.org/2000/svg")
  return svg({ width: "20px", height: "20px", viewBox: "0 0 24 24", fill: "none", xmlns: "http://www.w3.org/2000/svg" },
    path({ d: "M4 11.9999V8.43989C4 4.01989 7.13 2.2099 10.96 4.4199L14.05 6.1999L17.14 7.9799C20.97 10.1899 20.97 13.8099 17.14 16.0199L14.05 17.7999L10.96 19.5799C7.13 21.7899 4 19.9799 4 15.5599V11.9999Z", stroke: "#737373", "stroke-width": "1.5", "stroke-miterlimit": "10", "stroke-linecap": "round", "stroke-linejoin": "round" })
  )
}

// ── SuccessIndicator ───────────────────────────────────────────────────────

const SuccessIndicator = () => {
  const { svg, circle, line } = van.tags("http://www.w3.org/2000/svg")
  return svg({ width: "20px", height: "20px", viewBox: "0 0 20 20", xmlns: "http://www.w3.org/2000/svg" },
    circle({ stroke: "#81B284", fill: "#CEF6D1", cx: "10", cy: "10", r: "8" }),
    line({ x1: "6", y1: "10.4615385", x2: "8.46153846", y2: "12.9230769", stroke: "#0D4A11", "stroke-width": "1.5", "stroke-linecap": "square" }),
    line({ x1: "8.46153846", y1: "12.9230769", x2: "13.3846154", y2: "8", stroke: "#0D4A11", "stroke-width": "1.5", "stroke-linecap": "square" })
  )
}

// ── FailureIndicator ───────────────────────────────────────────────────────

const FailureIndicator = () => {
  const { svg, circle, line } = van.tags("http://www.w3.org/2000/svg")
  return svg({ width: "20px", height: "20px", viewBox: "0 0 20 20", xmlns: "http://www.w3.org/2000/svg" },
    circle({ cx: "8", cy: "8", r: "8", fill: "#F6CECE", stroke: "#B26868" }),
    line({ x1: "0.719389322", y1: "0.375", x2: "5.96938932", y2: "5.625", stroke: "#4A0D0D", "stroke-linecap": "square", "stroke-width": "1.5" }),
    line({ x1: "5.625", y1: "0.375", x2: "0.375", y2: "5.625", stroke: "#4A0D0D", "stroke-linecap": "square", "stroke-width": "1.5" })
  )
}

// ── ActivityIndicator ──────────────────────────────────────────────────────

const ActivityIndicator = () => {
  const { div } = van.tags
  return div({ id: "activity-indicator", class: "ispinner" },
    ...Array.from({ length: 8 }, () => div({ class: "ispinner-blade" }))
  )
}

// ── StatusIndicator ────────────────────────────────────────────────────────

const StatusIndicator = ({ status }) => {
  const { div } = van.tags
  return div({ class: "status-indicator zstack" },
    div({ id: "success-indicator", style: () => status.val === "success" ? "" : "display:none" }, SuccessIndicator()),
    div({ id: "failure-indicator", style: () => status.val === "failure" ? "" : "display:none" }, FailureIndicator())
  )
}

// ── ContainedImage ────────────────────────────────────────────────────────

export const ContainedImage = ({ src, width }) => {
  const { figure, img } = van.tags
  return figure({ class: "contained-image" },
    width
      ? img({ src, style: `--width:${width}` })
      : img({ src })
  )
}

// ── CodeGenerator ─────────────────────────────────────────────────────────

const Spacer = () => {
  const { div } = van.tags
  return div({ class: "spacer" })
}

export const LLM7 = () => {
  const { div, button, textarea, span } = van.tags

  const specification = van.state(`\nfunction testAdder() {
  const sut = new Adder(1,2);
  assertEqual(sut.result,3);
}

testAdder();`)
  const generatedCode = van.state("")
  const currentIteration = van.state(0)
  const status = van.state("idle")
  const maxIterations = 5

  const vm = CodeGenCore.llm7ViewModel(maxIterations, {
    onIteration: i => { currentIteration.val = i },
    onStatus: s => { status.val = s },
    onCode: c => { generatedCode.val = c }
  })

  const run = async () => {
    await vm.run(specification.val)
  }

  return div({ class: "codegen-container" },
    div({ class: "codegen-demo" },
      div({ id: "regular-version", class: "container hstack", style: "--spacing: 0"},
        div({ class: "left vstack" },
          div({ class: "header hstack" },
            button({
              id: "run-button",
              class: () => status.val,
              disabled: () => status.val === "loading",
              onclick: run
            }, PlayButton()),
             Spacer(),
          ),
          textarea({ id: "specs", oninput: e => specification.val = e.target.value }, specification.val)
        ),
        div({ class: () => `right vstack ${status.val}` },
          div({ class: "header hstack" },
            () => status.val === "loading" ? ActivityIndicator() : div(),
            StatusIndicator({ status })
          ),
          textarea({ id: "generated-code", readonly: true }, () => generatedCode.val),
          div({ class: () => `hstack ${status.val}`, id: "count" },
            Spacer(),
            span({ id: "iteration-count" }, () => `${currentIteration.val} of ${maxIterations}`)
          )
        )
      )
    )
  )
}

LLM7.dynamic = true
