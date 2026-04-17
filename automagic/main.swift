import Foundation

struct AutomagicCLI {
    
    func run(filePath: String) throws {
        let url = URL(fileURLWithPath: filePath)
        
        let input = try String(contentsOf: url, encoding: .utf8)
        
        let system = System()
        let result = system.parse(input)
        
        let generator = Generator()
        let generated = generator.generate(result)
        
        guard !generated.isEmpty else {
            return
        }
        
        let newContent = generated + "\n" + input
        
        try newContent.write(to: url, atomically: true, encoding: .utf8)
    }
}

// MARK: - Entry point

let args = CommandLine.arguments

guard args.count > 1 else {
    fputs("Usage: automagic <file.swift>\n", stderr)
    exit(1)
}

let filePath = args[1]

do {
    try AutomagicCLI().run(filePath: filePath)
} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}