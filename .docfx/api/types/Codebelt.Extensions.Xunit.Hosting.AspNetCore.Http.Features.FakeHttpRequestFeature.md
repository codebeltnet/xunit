---
uid: Codebelt.Extensions.Xunit.Hosting.AspNetCore.Http.Features.FakeHttpRequestFeature
example:
- *content
---

The following example creates a `FakeHttpRequestFeature` to simulate the HTTP request metadata in a unit test. The feature provides settable properties for the HTTP method, path, query string, and request body, allowing complete control over the request characteristics.

```csharp
using System;
using Codebelt.Extensions.Xunit.Hosting.AspNetCore.Http.Features;

namespace WebFixtureTests;

public class RequestFeatureExample
{
    public void Demonstrate()
    {
        var request = new FakeHttpRequestFeature { Method = "POST", Path = "/orders" };
        Console.WriteLine(request.Method);
        Console.WriteLine(request.Path);
    }
}

internal static class RunExample
{
    static void Main()
    {
        new RequestFeatureExample().Demonstrate();
    }
}
```

<!-- docfx-run-actions:start -->
<div class="docfx-run-actions" data-example-id="ed61ce26fa90b8f1f941d3f9"><a href="~/run-actions/ed61ce26fa90b8f1f941d3f9/native.ps1" data-transport="native">View Native Script</a> · <a href="~/run-actions/ed61ce26fa90b8f1f941d3f9/docker.ps1" data-transport="docker">View Docker Script</a></div>
<!-- docfx-run-actions:end -->
