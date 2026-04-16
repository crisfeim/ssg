import MiniTests 

import Foundation

import Foundation

struct AutomagicEngine {
	
	func parse(_ swift: String) -> String {
		let defined = findDefinedTypes(in: swift)
		let used    = findUsedTypesOrdered(in: swift)
		
		let missing = used.filter { !defined.contains($0) }
		
		guard !missing.isEmpty else { return swift }
		
		let stubs = missing
			.map { "struct \($0) {}" }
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
	
	// MARK: - Used types (ordered, deduplicated)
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

test("engine create more than a single missing class") {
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

test("engine create missing object with init") {
	let swiftcode = """
	test("some test") {
		let sut   = Unexistent(a: "", b: 0, c: 0.0, d: false)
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
		let sut   = Unexistent(a: "", b: 0, c: 0.0, d: false)
	}
	"""
	
	assertEqual(result, expected)
}
