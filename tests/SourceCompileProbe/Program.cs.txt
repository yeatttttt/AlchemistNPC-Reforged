using System.Text;
using Basic.Reference.Assemblies;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Microsoft.CodeAnalysis.Emit;

// The gate reads the local mod and tML assemblies only as Roslyn metadata references.
// The production output is emitted in memory, never written or loaded/executed.
if (args.Length != 4)
{
    Console.Error.WriteLine("Usage: Probe <checkout> <tML root> <tracked manifest> <Calamity reference>");
    return 2;
}

var repo = Path.GetFullPath(args[0]);
var tml = Path.GetFullPath(args[1]);
var manifest = args[2];
var calamity = Path.GetFullPath(args[3]);
var paths = Directory.EnumerateFiles(Path.Combine(tml, "Libraries"), "*.dll", SearchOption.AllDirectories)
    .Where(p => !p.EndsWith(".resources.dll", StringComparison.OrdinalIgnoreCase) &&
        !Path.GetRelativePath(Path.Combine(tml, "Libraries"), p).Split(Path.DirectorySeparatorChar).Any(x =>
            x == "Native" || x == "tModCodeAssist" || x.StartsWith("runtime", StringComparison.OrdinalIgnoreCase)))
    .OrderBy(p => p, StringComparer.Ordinal).ToList();
paths.Insert(0, Path.Combine(tml, "tModLoader.dll"));
paths.Add(calamity);
var references = paths.Select(p => MetadataReference.CreateFromFile(p)).Concat(Net80.References.All).ToArray();
var parse = new CSharpParseOptions(LanguageVersion.CSharp12,
    preprocessorSymbols: new[] { "FNA", "TML_2026_10", "JETBRAINS_ANNOTATIONS" });
var names = File.ReadAllLines(manifest);
if (names.Length == 0 || names.Distinct(StringComparer.Ordinal).Count() != names.Length)
{
    Console.Error.WriteLine("Invalid or duplicated source manifest.");
    return 2;
}
var trees = names.Select(name =>
{
    var path = Path.GetFullPath(Path.Combine(repo, name));
    var relative = Path.GetRelativePath(repo, path);
    if (Path.IsPathRooted(relative) || relative == ".." || relative.StartsWith(".." + Path.DirectorySeparatorChar, StringComparison.Ordinal) ||
        relative.StartsWith("tests" + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase) ||
        !relative.EndsWith(".cs", StringComparison.OrdinalIgnoreCase))
        throw new InvalidDataException("Manifest entry is not a production source path.");
    return CSharpSyntaxTree.ParseText(File.ReadAllText(path), parse, name, Encoding.UTF8);
}).ToArray();
var options = new CSharpCompilationOptions(OutputKind.DynamicallyLinkedLibrary,
    optimizationLevel: OptimizationLevel.Release, assemblyIdentityComparer: DesktopAssemblyIdentityComparer.Default, allowUnsafe: false);
var compilation = CSharpCompilation.Create("AlchemistNPCRebornAgain", trees, references, options);
using var assembly = new MemoryStream();
using var pdb = new MemoryStream();
var outcome = compilation.Emit(assembly, pdb, options: new EmitOptions(debugInformationFormat: DebugInformationFormat.PortablePdb));
var messages = outcome.Diagnostics.Where(d => d.Severity >= DiagnosticSeverity.Warning).ToArray();
Console.WriteLine($"Sources: {trees.Length}; tML refs: {paths.Count}; net8 refs: {Net80.References.All.Count()}; emit: {outcome.Success}; bytes: {assembly.Length}");
foreach (var group in messages.GroupBy(d => new { d.Severity, d.Id }).OrderBy(g => g.Key.Severity).ThenBy(g => g.Key.Id))
    Console.WriteLine($"{group.Key.Severity} {group.Key.Id}: {group.Count()}");
foreach (var error in messages.Where(d => d.Severity == DiagnosticSeverity.Error).Take(100))
    Console.Error.WriteLine(error);
return outcome.Success ? 0 : 1;
