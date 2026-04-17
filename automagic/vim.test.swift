import MiniTests


test("some testing") {
	let sut      = VimEngine()
	let initial  = VimState(x: 1, text: "hello")
	let expected = VimState(x: 2, text: "hello")
	let newState: VimState = sut.apply("l", to: initial)
	sut.call()
	assertEqual(expected, newState)
}