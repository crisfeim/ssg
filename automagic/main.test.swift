import MiniTests 
import Foundation

struct System {
    func parse(_ input: String) -> InferenceResult {
        let lines = input.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        
        // --- Pre-pass: collect already-declared structs and their methods ---
        let existing = collectExistingDeclarations(lines)
        
        // Reemplaza la declaración de varToType y el for loop:
        var varToType: [(varName: String, typeName: String, properties: [Param])] = []
        var varTypeContext: [String: String] = [:]  // NEW
        var typeFunctions: [String: [Function]] = [:]
        var typeOrder: [String] = []
        
        for line in lines {
            if let match = matchInstantiation(line) {
                varToType.append((match.varName, match.typeName, match.params))
                varTypeContext[match.varName] = match.typeName  // NEW
                if existing[match.typeName] == nil && !typeOrder.contains(match.typeName) {
                    typeOrder.append(match.typeName)
                    typeFunctions[match.typeName] = []
                }
            } else if let match = matchMethodCall(line, context: varTypeContext) {  // CHANGED
                guard let entry = varToType.first(where: { $0.varName == match.receiverVar }) else { continue }
                let existingMethods = existing[entry.typeName] ?? []
                guard !existingMethods.contains(match.methodName) else { continue }
                let parentExists = existing[entry.typeName] != nil
                let fn = Function(name: match.methodName, params: match.params, returnType: match.returnType, parentExists: parentExists)
                if !typeOrder.contains(entry.typeName) {
                    typeOrder.append(entry.typeName)
                }
                typeFunctions[entry.typeName, default: []].append(fn)
            }
        }
        
        // Only emit a TypeDeclaration if it has inferred functions (or was not pre-existing)
        let decls = typeOrder.compactMap { typeName -> TypeDeclaration? in
            let props = varToType.first(where: { $0.typeName == typeName })?.properties ?? []
            let fns = typeFunctions[typeName] ?? []
            // If the type was already declared AND has no new functions, drop it
            if existing[typeName] != nil && fns.isEmpty { return nil }
            return TypeDeclaration(name: typeName, properties: props, functions: fns)
        }
        
        return InferenceResult(types: decls)
    }
    
    private func matchMethodCall(_ line: String, context: [String: String]) -> MethodCallMatch? {
        let withReturn = #"^let\s+\w+\s*:\s*(\w+)\s*=\s*(\w+)\.(\w+)\((.*)\)\s*$"#
        if let match = firstRegexMatch(pattern: withReturn, in: line), match.count >= 5 {
            return MethodCallMatch(receiverVar: match[2], methodName: match[3], params: parseArgs(match[4], context: context), returnType: match[1])
        }
        let noReturn = #"^(\w+)\.(\w+)\((.*)\)\s*$"#
        if let match = firstRegexMatch(pattern: noReturn, in: line), match.count >= 4 {
            return MethodCallMatch(receiverVar: match[1], methodName: match[2], params: parseArgs(match[3], context: context), returnType: nil)
        }
        return nil
    }
    
    /// First pass: parse `struct Name { func f() {} ... }` blocks.
    /// Returns a dict of typeName → Set of already-defined method names.
    private func collectExistingDeclarations(_ lines: [String]) -> [String: Set<String>] {
        var result: [String: Set<String>] = [:]
        var currentStruct: String? = nil
        var braceDepth = 0
        
        for line in lines {
            // Detect struct declaration
            if let match = firstRegexMatch(pattern: #"^(?:struct|extension)\s+(\w+)"#, in: line), match.count >= 2 {
                currentStruct = match[1]
                if result[match[1]] == nil { result[match[1]] = [] }
            }
            // Track brace depth to know when we leave the struct body
            let opens  = line.filter { $0 == "{" }.count
            let closes = line.filter { $0 == "}" }.count
            braceDepth += opens - closes
            if braceDepth <= 0 { currentStruct = nil; braceDepth = 0 }
            
            // Detect func declarations inside the struct
            if let s = currentStruct,
               let match = firstRegexMatch(pattern: #"^func\s+(\w+)\s*\("#, in: line),
               match.count >= 2 {
                result[s, default: []].insert(match[1])
            }
        }
        return result
    }
    
    // MARK: - Matching helpers
    
    private struct InstantiationMatch {
        let varName: String
        let typeName: String
        let params: [Param]
    }
    
    private struct MethodCallMatch {
        let receiverVar: String
        let methodName: String
        let params: [Param]
        let returnType: String?
    }
    
    private func matchInstantiation(_ line: String) -> InstantiationMatch? {
        let pattern = #"^let\s+(\w+)\s*=\s*([A-Z]\w*)\((.*)\)\s*$"#
        guard let match = firstRegexMatch(pattern: pattern, in: line),
              match.count >= 4 else { return nil }
        return InstantiationMatch(varName: match[1], typeName: match[2], params: parseArgs(match[3]))
    }
    
    private func matchMethodCall(_ line: String) -> MethodCallMatch? {
        let withReturn = #"^let\s+\w+\s*:\s*(\w+)\s*=\s*(\w+)\.(\w+)\((.*)\)\s*$"#
        if let match = firstRegexMatch(pattern: withReturn, in: line), match.count >= 5 {
            return MethodCallMatch(receiverVar: match[2], methodName: match[3], params: parseArgs(match[4]), returnType: match[1])
        }
        let noReturn = #"^(\w+)\.(\w+)\((.*)\)\s*$"#
        if let match = firstRegexMatch(pattern: noReturn, in: line), match.count >= 4 {
            return MethodCallMatch(receiverVar: match[1], methodName: match[2], params: parseArgs(match[3]), returnType: nil)
        }
        return nil
    }
    
    // MARK: - Argument parsing
    
    /// Splits top-level arguments (respects nested parentheses) and infers types
    private func parseArgs(_ argsString: String, context: [String: String] = [:]) -> [Param] {
        let trimmed = argsString.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        let rawArgs = splitTopLevel(trimmed)
        return rawArgs.map { inferParam($0.trimmingCharacters(in: .whitespaces), context: context) }
    }
    
    
    /// Split by commas, ignoring commas inside nested parentheses
    private func splitTopLevel(_ s: String) -> [String] {
        var result: [String] = []
        var depth = 0
        var current = ""
        for ch in s {
            if ch == "(" { depth += 1 }
            else if ch == ")" { depth -= 1 }
            if ch == "," && depth == 0 {
                result.append(current)
                current = ""
            } else {
                current.append(ch)
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }
    
    /// Given a raw argument token like `b: false` or `""` infer label and type
    private func inferParam(_ arg: String, context: [String: String] = [:]) -> Param {
        let labelPattern = #"^(\w+)\s*:\s*(.+)$"#
        if let match = firstRegexMatch(pattern: labelPattern, in: arg), match.count >= 3 {
            let label = match[1]
            let value = match[2].trimmingCharacters(in: .whitespaces)
            return Param(label, inferType(value, context: context))
        } else {
            return Param(nil, inferType(arg, context: context))
        }
    }    
    
    /// Infer Swift type from a literal or constructor expression
    private func inferType(_ value: String, context: [String: String] = [:]) -> String {
        if value.hasPrefix("\"") { return "String" }
        if value == "true" || value == "false" { return "Bool" }
        if value.contains("."), Double(value) != nil { return "Double" }
        if Int(value) != nil { return "Int" }
        let ctorPattern = #"^([A-Z]\w*)\(.*\)$"#
        if let match = firstRegexMatch(pattern: ctorPattern, in: value), match.count >= 2 {
            return match[1]
        }
        if let resolved = context[value] { return resolved }  // NEW
        return "Any"
    }    
    // MARK: - Regex utility
    
    private func firstRegexMatch(pattern: String, in string: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(string.startIndex..., in: string)
        guard let match = regex.firstMatch(in: string, range: range) else { return nil }
        return (0..<match.numberOfRanges).map { i -> String in
            let r = match.range(at: i)
            if let swiftRange = Range(r, in: string) {
                return String(string[swiftRange])
            }
            return ""
        }
    }
}

struct Generator {
    func generate(_ result: InferenceResult) -> String {
        result.types.map { generateType($0) }.joined(separator: "\n\n")
    }
    
    private func generateType(_ decl: TypeDeclaration) -> String {
        // Determine if ALL functions share the same parentExists value.
        // A type is "pre-existing" when at least one function has parentExists = true
        // (they all share the same value by construction, but we check safely).
        let parentExists = decl.functions.first?.parentExists ?? false
        
        if parentExists {
            return generateExtension(decl)
        } else {
            return generateStruct(decl)
        }
    }
    
    private func generateStruct(_ decl: TypeDeclaration) -> String {
        var lines: [String] = []
        lines.append("struct \(decl.name) {")
        
        // Stored properties
        for prop in decl.properties {
            let name = prop.label ?? "value"
            lines.append("    let \(name): \(prop.type)")
        }
        
        // init with self-assignments
        if !decl.properties.isEmpty {
            let paramList = decl.properties.map { renderParam($0) }.joined(separator: ", ")
            lines.append("    init(\(paramList)) {")
            for prop in decl.properties {
                let name = prop.label ?? "value"
                lines.append("        self.\(name) = \(name)")
            }
            lines.append("    }")
        }
        
        // methods
        for fn in decl.functions {
            lines.append("    \(renderFunc(fn))")
        }
        
        lines.append("}")
        return lines.joined(separator: "\n")
    }
    
    private func generateExtension(_ decl: TypeDeclaration) -> String {
        var lines: [String] = []
        lines.append("extension \(decl.name) {")
        
        for fn in decl.functions {
            lines.append("    \(renderFunc(fn))")
        }
        
        lines.append("}")
        return lines.joined(separator: "\n")
    }
    
    // MARK: - Rendering helpers
    
    private func renderFunc(_ fn: Function) -> String {
        let paramList = fn.params.map { renderParam($0) }.joined(separator: ", ")
        let ret = fn.returnType.map { " -> \($0)" } ?? ""
        return "func \(fn.name)(\(paramList))\(ret) {}"
    }
    
    private func renderParam(_ p: Param) -> String {
        if let label = p.label {
            return "\(label): \(p.type)"
        } else {
            return "_ value: \(p.type)"
        }
    }
}

// MARK: - Data types (as provided)

struct InferenceResult: Equatable {
    let types: [TypeDeclaration]
}
struct TypeDeclaration: Equatable {
    let name: String
    let properties: [Param]
    let functions: [Function]
}
struct Param: Equatable {
    let label: String?
    let type: String
    init(_ l: String?, _ t: String) {
        label = l
        type = t
    }
}
struct Function: Equatable {
    let name: String
    let params: [Param]
    let returnType: String?
    let parentExists: Bool
    init(name n: String, params p: [Param] = [], returnType r: String? = nil, parentExists e: Bool = false) {
        name = n
        params = p
        returnType = r
        parentExists = e
    }
}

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