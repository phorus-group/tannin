import CompatData
import Foundation

let arguments = CommandLine.arguments.dropFirst()
guard arguments.count == 1, let folder = arguments.first else {
    FileHandle.standardError.write(Data("usage: compat-check <compat-data folder>\n".utf8))
    exit(2)
}

do {
    let result = try Checker(root: URL(filePath: folder)).check()
    for problem in result.problems {
        print(problem)
    }
    print("\(result.files) files checked, \(result.problems.count) problems")
    exit(result.problems.isEmpty ? 0 : 1)
} catch {
    FileHandle.standardError.write(Data("compat-check: cannot read \(folder): \(error.localizedDescription)\n".utf8))
    exit(2)
}
