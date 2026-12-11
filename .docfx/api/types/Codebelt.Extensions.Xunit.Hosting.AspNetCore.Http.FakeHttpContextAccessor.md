---
uid: Codebelt.Extensions.Xunit.Hosting.AspNetCore.Http.FakeHttpContextAccessor
example:
- *content
---

The following example creates a `FakeHttpContextAccessor` instance for unit testing code that depends on `IHttpContextAccessor`. The fake initializes a `DefaultHttpContext` with `FakeHttpRequestFeature` and `FakeHttpResponseFeature`, providing a complete HTTP context without running a real server.

```csharp
using System;
using Codebelt.Extensions.Xunit.Hosting.AspNetCore.Http;

namespace WebFixtureTests;

public class HttpContextExample
{
    public void Demonstrate()
    {
        var accessor = new FakeHttpContextAccessor();
        Console.WriteLine(accessor.HttpContext.Request.Method);
        Console.WriteLine(accessor.HttpContext.Request.Path);
    }
}

internal static class RunExample
{
    static void Main()
    {
        new HttpContextExample().Demonstrate();
    }
}
```

<!-- docfx-run-actions:start -->
<div class="docfx-run-actions" data-example-id="7db9e79120d621327c8738b3"><a href="~/run-actions/7db9e79120d621327c8738b3/native.ps1" data-transport="native">View Native Script</a> · <a href="~/run-actions/7db9e79120d621327c8738b3/docker.ps1" data-transport="docker">View Docker Script</a></div>
<!-- docfx-run-actions:end -->
