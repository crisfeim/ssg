import MiniTests 

import Foundation

import Foundation

struct AutomagicEngine {
	
	func parse(_ swift: String) -> String {
		
		let defined = findDefinedTypes(in: swift)
		let used = findUsedTypesOrdered(in: swift)
		let initInfo = findInitArguments(in: swift)
		
		let missing = used.filter { !defined.contains($0) }
		
		guard !missing.isEmpty else { return swift }
		
		let stubs = missing.map { type -> String in
			
			if let props = initInfo[type] {
				
				let bodyLines = props.map { "let \($0.0): \($0.1)" }
				let body = indent(bodyLines, by: 1)
				
				return """
				struct \(type) {
				\(body)
				}
				"""
				
			} else {
				return "struct \(type) {}"
			}
		}
		.joined(separator: "\n")
		
		return insertAfterImports(swift, stubs: stubs)
	}
	
	// MARK: - Defined types
	
	private func findDefinedTypes(in text: String) -> Set<String> {
		let pattern = #"\b(struct|class|enum|actor)\s+([A-Z][A-Za-z0-9_]*)"#
		let regex = try! NSRegularExpression(pattern: pattern)
		let range = NSRange(text.startIndex..., in: text)
		
		let matches = regex.matches(in: text, range: range)
		
		var result = Set<String>()
		
		for match in matches {
			guard let r = Range(match.range(at: 2), in: text) else { continue }
			result.insert(String(text[r]))
		}
		
		return result
	}
	
	// MARK: - Used types
	
	private func findUsedTypesOrdered(in text: String) -> [String] {
		let pattern = #"\b([A-Z][A-Za-z0-9_]*)\s*\("#
		let regex = try! NSRegularExpression(pattern: pattern)
		let range = NSRange(text.startIndex..., in: text)
		
		let matches = regex.matches(in: text, range: range)
		
		var seen = Set<String>()
		var ordered: [String] = []
		
		for match in matches {
			guard let r = Range(match.range(at: 1), in: text) else { continue }
			let name = String(text[r])
			
			if !seen.contains(name) {
				seen.insert(name)
				ordered.append(name)
			}
		}
		
		return ordered
	}
	
	// MARK: - Init inference
	
	private func findInitArguments(in text: String) -> [String: [(String, String)]] {
		
		let pattern = #"\b([A-Z][A-Za-z0-9_]*)\s*\(([^)]*)\)"#
		let regex = try! NSRegularExpression(pattern: pattern)
		let range = NSRange(text.startIndex..., in: text)
		
		let matches = regex.matches(in: text, range: range)
		
		var result: [String: [(String, String)]] = [:]
		
		for match in matches {
			
			guard
				let typeRange = Range(match.range(at: 1), in: text),
				let argsRange = Range(match.range(at: 2), in: text)
			else { continue }
			
			let typeName = String(text[typeRange])
			let args = String(text[argsRange])
			
			let parsed = parseArgs(args)
			
			if !parsed.isEmpty {
				result[typeName] = parsed
			}
		}
		
		return result
	}
	
	private func parseArgs(_ args: String) -> [(String, String)] {
		
		return args
			.split(separator: ",")
			.compactMap { part in
				
				let clean = part.trimmingCharacters(in: .whitespaces)
				
				guard let colon = clean.firstIndex(of: ":") else { return nil }
				
				let label = String(clean[..<colon])
					.trimmingCharacters(in: .whitespaces)
				
				let value = String(clean[clean.index(after: colon)...])
					.trimmingCharacters(in: .whitespaces)
				
				let type = inferType(from: value)
				
				return (label, type)
			}
	}
	
	private func inferType(from value: String) -> String {
		
		if value.hasPrefix("\"") { return "String" }
		if value == "true" || value == "false" { return "Bool" }
		if value.contains(".") { return "Double" }
		if Int(value) != nil { return "Int" }
		
		return "Any"
	}
	
	// MARK: - Indentation
	
	private func indent(_ lines: [String], by level: Int) -> String {
		let pad = String(repeating: "\t", count: level)
		
		return lines
			.map { pad + $0 }
			.joined(separator: "\n")
	}
	
	// MARK: - Output
	
	private func insertAfterImports(_ text: String, stubs: String) -> String {
		
		let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
		
		var result: [String] = []
		var inserted = false
		
		for line in lines {
			
			if !inserted && !line.starts(with: "import") {
				result.append(stubs)
				inserted = true
			}
			
			result.append(String(line))
		}
		
		if !inserted {
			result.append(stubs)
		}
		
		return result.joined(separator: "\n")
	}
}

test("engine creates missing class") {
	let swiftcode = """
	test("some test") {
		let sut = Unexistent()
	}
	"""
	
	let sut = AutomagicEngine()
	let result = sut.parse(swiftcode)
	let expected = """
	struct Unexistent {}
	test("some test") {
		let sut = Unexistent()
	}
	"""
	
	assertEqual(result, expected)
}

test("engine creates more than a single missing class") {
	let swiftcode = """
	test("some test") {
		let sut   = Unexistent()
		let sut_2 = Another()
	}
	"""
	
	let sut = AutomagicEngine()
	let result = sut.parse(swiftcode)
	let expected = """
	struct Unexistent {}
	struct Another {}
	test("some test") {
		let sut   = Unexistent()
		let sut_2 = Another()
	}
	"""
	
	assertEqual(result, expected)
}

test("engine creates missing object with init with primitives") {
	let swiftcode = """
	test("some test") {
		let sut = Unexistent(a: "", b: 0, c: 0.0, d: false)
	}
	"""
	
	let sut = AutomagicEngine()
	let result = sut.parse(swiftcode)
	let expected = """
	struct Unexistent {
		let a: String
		let b: Int
		let c: Double
		let d: Bool
	}
	test("some test") {
		let sut = Unexistent(a: "", b: 0, c: 0.0, d: false)
	}
	"""
	
	assertEqual(result, expected)
}
