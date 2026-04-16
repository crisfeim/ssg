import MiniTests


test("some testing") {
	let sut      = VimEngine()
	let initial  = VimState(x: 1, text: "hello")
	let expected = VimState(x: 2, text: "hello")
	let newState = sut.apply("l", to: initial)
	assertEqual(expected, newState)
}