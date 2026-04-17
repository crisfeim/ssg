import MiniTests 
import Foundation

test("system returns struct with no parameters in init") {
	let sut = System()
	let input = #"let sut = Some()"#
	let result = sut.parse(input)
	let expected = InferenceResult(types: [
		TypeDeclaration(name: "Some", properties: [], functions: [])
	])
	assertEqual(result, expected)
}

test("system returns struct with explicit parameters in init") {
	let sut = System()
	let input = #"let sut = Some("", b: false, c: 0, d: 0.0, t: Custom())"#
	let result = sut.parse(input)
	let expected = InferenceResult(types: [
		TypeDeclaration(name: "Some", properties: [
			Param(nil,"String"), 
			Param("b","Bool"), 
			Param("c", "Int"), 
			Param("d", "Double"),
			Param("t", "Custom")
		], functions: [])
	])
	assertEqual(result, expected)
}

test("system returns method with no parameters & no return type") {
	let sut = System()
	let input = """
	let sut = Some()
	sut.call()
	"
	"""
	let result = sut.parse(input)
	let expected = InferenceResult(types: [
		TypeDeclaration(name: "Some", properties: [], functions: [Function(name: "call")])
	])
	assertEqual(result, expected)
}

test("system returns method with parameters & no return type") {
	let sut = System()
	let input = """
	let sut = Some()
	sut.call("", b: false, c: 0, d: 0.0, t: Custom())
	"
	"""
	let result = sut.parse(input)
	let expected = InferenceResult(types: [
		TypeDeclaration(
			name: "Some", 
			properties: [], 
			functions: [
				Function(
					name: "call", 
					params: [
						Param(nil,"String"), 
						Param("b","Bool"), 
						Param("c", "Int"), 
						Param("d", "Double"),
						Param("t", "Custom")
					]
				)
			]
		)
	])
	assertEqual(result, expected)
}

test("system returns method with parameters & return type") {
	let sut = System()
	let input = """
	let sut = Some()
	let r: String = sut.call("", b: false, c: 0, d: 0.0, t: Custom())
	"
	"""
	let result = sut.parse(input)
	let expected = InferenceResult(types: [
		TypeDeclaration(
			name: "Some", 
			properties: [], 
			functions: [
				Function(
					name: "call", 
					params: [
						Param(nil,"String"), 
						Param("b", "Bool"),
						Param("c", "Int"), 
						Param("d", "Double"),
						Param("t", "Custom")
					],
					returnType: "String"
				)
			]
		)
	])
	assertEqual(result, expected)
}


test("system returns multiple structures") {
	let sut = System()
    let input = """
    let a = A()
    let b = B()
    """
	let result = sut.parse(input)
	let expected = InferenceResult(types: [
		TypeDeclaration(
			name: "A", 
			properties: [], 
			functions: []
		),
		TypeDeclaration(
			name: "B", 
			properties: [], 
			functions: []
		),
	])
	assertEqual(result, expected)
}

test("system doesn't return existent structure") {
    let sut = System()
    let input = """
    struct A {}
    let a = A()
    """
    let result = sut.parse(input)
    let expected = InferenceResult(types: [])
    assertEqual(result, expected)
}


test("system return only non-existent method") {
    let sut = System()
    let input = """
    struct A {
        func some() {}
    }
    let a = A()
    a.call()
    """
    let result = sut.parse(input)
    let expected = InferenceResult(types: [
        TypeDeclaration(
            name: "A", 
            properties: [], 
            functions: [Function(name: "call", parentExists: true)]
        )
        ,
    ])
    assertEqual(result, expected)
}

test("real world case") {
    let sut = System()
    let input = """
    let sut = VimEngine()
    let initial = VimState(x: 1, text: "hello")
    let expected = VimState(x: 2, text: "hello")
    let newState: VimState = sut.apply("l", to: initial)
    """
    let result = sut.parse(input)
    let expected = InferenceResult(types: [
        TypeDeclaration(name: "VimEngine", properties: [], functions: [
            Function(name: "apply", params: [
                Param(nil, "String"),
                Param("to", "VimState")
            ], returnType: "VimState")
        ]),
        TypeDeclaration(name: "VimState", properties: [
            Param("x", "Int"),
            Param("text", "String")
        ], functions: [])
    ])
    assertEqual(result, expected)
}

test("methods defined in extension are not inferred") {
    let sut = System()
    
    let input = """
    extension A {
        func call() {}
    }

    let a = A()
    a.call()
    """
    
    let result = sut.parse(input)
    
    let expected = InferenceResult(types: [])
    
    assertEqual(result, expected)
}

  test("some testing") {
    let sut = System()
    let input = """
    struct VimEngine {
        func apply(_ value: String, to: Any) -> VimState {}
    }
    struct VimState {
        init(x: Int, text: String) {}
    }
    extension VimEngine {
        func call() {}
    }i
    let sut = VimEngine()
    let initial = VimState(x: 1, text: "hello")
    let expected = VimState(x: 2, text: "hello")
    let newState: VimState = sut.apply("l", to: initial)
    sut.call()
    """
        
    let result = sut.parse(input)
        
    let expected = InferenceResult(types: [])
    assertEqual(result, expected)
}

test("resolves variable type from previous instantiation") {
    let sut = System()
    let input = """
    let initial = VimState(x: 1, text: "hello")
    let engine = VimEngine()
    engine.apply(initial)
    """
    let result = sut.parse(input)
    let expected = InferenceResult(types: [
        TypeDeclaration(name: "VimState", properties: [
            Param("x", "Int"),
            Param("text", "String")
        ], functions: []),
        TypeDeclaration(name: "VimEngine", properties: [], functions: [
            Function(name: "apply", params: [Param(nil, "VimState")])
        ])
    ])
    assertEqual(result, expected)
}

test("resolves variable type with label") {
    let sut = System()
    let input = """
    let state = VimState(x: 1, text: "hello")
    let engine = VimEngine()
    engine.apply("l", to: state)
    """
    let result = sut.parse(input)
    // to: debería ser VimState, no Any
    let applyFn = result.types
        .first { $0.name == "VimEngine" }?
        .functions.first { $0.name == "apply" }
    assertEqual(applyFn?.params[1], Param("to", "VimState"))
}
