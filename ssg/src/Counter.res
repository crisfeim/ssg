open VanJS

type props = {
    start: int
}

let init = (props) => {
    let counter = state(props.start)
    span(
        "❤️ ", counter, " ",
        button({"onclick": () => counter.val = counter.val + 1}, "👍"),
        button({"onclick": () => counter.val = counter.val - 1}, "👎"),
      )
}
