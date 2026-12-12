---
uid: Codebelt.Extensions.Xunit.StringExtensions
example:
- *content
---

Normalize text that arrives with mixed line endings, such as file content written on another platform, before comparing or displaying it. `StringExtensions` ships only in the `netstandard2.0` asset of `Codebelt.Extensions.Xunit`, where the platform `string` type has no line-ending normalization; on .NET 10 and .NET 11 the platform provides an instance method with the same name, so this extension is not present in those assets.

```csharp
using System;
using Codebelt.Extensions.Xunit;
using Xunit;

namespace Example.Tests;

public class LineEndingsTest : Test
{
    public LineEndingsTest(ITestOutputHelper output) : base(output) { }

    [Fact]
    public void ShouldNormalizeMixedLineEndings()
    {
        var text = "first\r\nsecond\nthird";

        var normalized = text.ReplaceLineEndings();

        Assert.Equal("first" + Environment.NewLine + "second" + Environment.NewLine + "third", normalized);
    }
}
```

<!-- docfx-run-actions:start -->
<div class="docfx-run-actions" data-example-id="711a77f22619acdb184e6f07"><a href="~/run-actions/711a77f22619acdb184e6f07/native.ps1" data-transport="native">View Native Script</a></div>
<!-- docfx-run-actions:end -->

---
uid: Codebelt.Extensions.Xunit.StringExtensions.ReplaceLineEndings(System.String)
example:
- *content
---

Use the parameterless overload when every line ending should become the platform default, `Environment.NewLine`, without choosing a replacement yourself.

```csharp
using System;
using Codebelt.Extensions.Xunit;
using Xunit;

namespace Example.Tests;

public class DefaultLineEndingsTest : Test
{
    public DefaultLineEndingsTest(ITestOutputHelper output) : base(output) { }

    [Fact]
    public void ShouldReplaceCrAndLfWithEnvironmentNewLine()
    {
        var text = "alpha\rbeta\n";

        var normalized = text.ReplaceLineEndings();

        Assert.Equal("alpha" + Environment.NewLine + "beta" + Environment.NewLine, normalized);
    }
}
```

<!-- docfx-run-actions:start -->
<div class="docfx-run-actions" data-example-id="2ac9ae19d23c74b7013e9d7b"><a href="~/run-actions/2ac9ae19d23c74b7013e9d7b/native.ps1" data-transport="native">View Native Script</a></div>
<!-- docfx-run-actions:end -->

---
uid: Codebelt.Extensions.Xunit.StringExtensions.ReplaceLineEndings(System.String,System.String)
example:
- *content
---

Supply replacement text when each line break should become a visible separator, for example when the normalized text feeds a line-oriented parser or a single-line display value.

```csharp
using Codebelt.Extensions.Xunit;
using Xunit;

namespace Example.Tests;

public class CustomLineEndingsTest : Test
{
    public CustomLineEndingsTest(ITestOutputHelper output) : base(output) { }

    [Fact]
    public void ShouldReplaceEveryLineEndingWithPipe()
    {
        var text = "first\r\nsecond\nthird\rfourth";

        var normalized = text.ReplaceLineEndings("|");

        Assert.Equal("first|second|third|fourth", normalized);
    }
}
```

<!-- docfx-run-actions:start -->
<div class="docfx-run-actions" data-example-id="1a685634a86cc1360e65f862"><a href="~/run-actions/1a685634a86cc1360e65f862/native.ps1" data-transport="native">View Native Script</a></div>
<!-- docfx-run-actions:end -->
