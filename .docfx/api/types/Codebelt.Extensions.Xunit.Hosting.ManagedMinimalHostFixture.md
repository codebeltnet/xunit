---
uid: Codebelt.Extensions.Xunit.Hosting.ManagedMinimalHostFixture
example:
- *content
---

The following example uses `ManagedMinimalHostFixture` as the fixture type for a minimal host test class. The fixture automatically starts the minimal host and makes it available for the test duration, then disposes it. This is ideal for lean test scenarios that do not need the full generic host.

```csharp
using Codebelt.Extensions.Xunit.Hosting;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Xunit;

namespace HostFixtureTests;

public class MinimalWorkerTest : MinimalHostTest<ManagedMinimalHostFixture>
{
    public MinimalWorkerTest(ManagedMinimalHostFixture hostFixture, ITestOutputHelper output) : base(hostFixture, output)
    {
    }

    protected override void ConfigureHost(IHostApplicationBuilder hb)
    {
        hb.Services.AddSingleton<MetricsTracker>();
        hb.Services.AddXunitTestLogging();
    }

    [Fact]
    public void Host_ShouldNotBeNull()
    {
        Assert.NotNull(Host);
        var lifetime = Host.Services.GetRequiredService<IHostApplicationLifetime>();
        Assert.True(lifetime.ApplicationStarted.IsCancellationRequested);
        Assert.Same(
            Host.Services.GetRequiredService<MetricsTracker>(),
            Host.Services.GetRequiredService<MetricsTracker>());
    }
}

public class MetricsTracker;
```

<!-- docfx-run-actions:start -->
<div class="docfx-run-actions" data-example-id="614d5d0ba6913aac48c23745"><a href="~/run-actions/614d5d0ba6913aac48c23745/native.ps1" data-transport="native">View Native Script</a> · <a href="~/run-actions/614d5d0ba6913aac48c23745/docker.ps1" data-transport="docker">View Docker Script</a></div>
<!-- docfx-run-actions:end -->
