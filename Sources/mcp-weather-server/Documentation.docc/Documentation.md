# ``mcp_weather_server``

AI Cookbook: a durable MCP tool server. An MCP server exposes weather tools to an AI client over
stdio. Each tool call starts a Temporal Workflow, and the Workflow calls the National Weather
Service (NWS) API through an Activity. The tool handler holds no business logic, and every HTTP
call is retried and recorded in the Workflow's history.

## Features

- ``mcp_weather_server``: a `worker` subcommand (the default) that hosts the `GetAlerts` and
  `GetForecast` Workflows and the `WeatherActivities` container, and a `weathermcp` subcommand that
  runs the MCP server on stdio.
- MCP server: `WeatherMCP` registers two tools, `alerts` and `forecast`. It validates the
  arguments, starts the matching Workflow on the configured task queue `weather-task-queue`,
  waits for the result and returns it as a text block. A missing or mistyped argument becomes an MCP
  invalid-params error, and an unknown tool name returns an error result.
- Workflows: `GetAlerts` fetches the active alerts for a US state and joins them with `---`
  separators. `GetForecast` makes two requests, first the NWS points lookup for the grid forecast
  URL and then the forecast itself, and formats the next five periods.
- Weather Activity: `WeatherActivities.makeNWSRequest` performs the HTTP request with
  `HTTPClient`, a 5-second timeout and a 1 MiB cap on the buffered body. It decodes the body into a
  `JSONValue`, which keeps the Activity free of NWS-specific types. A response with any status
  other than 200 returns `nil`, and the Workflow turns that into a readable message.
- Retry policy: every Activity call uses a 2-second constant interval, no attempt limit and a
  40-second schedule-to-close timeout. The timeout is what bounds the retries.

## Prerequisites

- Swift 6.4 or later.
- The Temporal CLI (`brew install temporal`), for a local development server.
- An MCP client that can launch a stdio server, such as Claude Code.
- Network access to `api.weather.gov`. The NWS API covers the United States only.

## Installation

```bash
git clone <https://github.com/sanselme/st.git>
cd st
swift build
```

## Usage

Start a development server in its own terminal:

```bash
temporal server start-dev
```

Start the worker in a second terminal. It runs until it receives `SIGINT` or `SIGTERM`:

```bash
swift run mcp-weather-server worker
```

Register the MCP server with your client. A project-level `.mcp.json` looks like this:

```json
{
  "mcpServers": {
    "weather": {
      "command": "mcp-weather-server",
      "args": ["weathermcp"]
    }
  }
}
```

The client launches the server itself and talks to it over stdio, so the `command` must resolve on
its `PATH`. Use the absolute path to the built product if it does not. Then ask a question such as
`What is the weather like in San Francisco, CA?`. The client calls `forecast` with the latitude and
longitude, and the reply carries the next five forecast periods.

> [!IMPORTANT]
> The worker must be running before the first tool call. The MCP server only starts Workflows. If
> no worker polls that task queue, the call waits for one or fails, and the client reports the
> tool as failed. Start the worker first, then retry.

### Tools

| Tool       | Input                   | Returns                                                       |
| ---------- | ----------------------- | ------------------------------------------------------------- |
| `alerts`   | `state`                 | Event, area, severity, description and instructions per alert |
| `forecast` | `latitude`, `longitude` | Name, temperature, wind and detailed forecast for 5 periods   |

`state` is a two-letter US state code such as `CA`. `latitude` and `longitude` are numbers. A tool
whose Workflow cannot reach the NWS API returns a short explanation, such as
`Unable to fetch alerts or no alerts found.`, instead of an error.

### From tool call to Workflow

The tool handler starts the Workflow and waits for its result. The Workflow ID comes from the
arguments:

```swift
return try await client.startWorkflow(
  type: GetAlerts.self,
  options: .init(
    id: "alerts-\(state.lowercased())",
    taskQueue: taskQueue,
  ),
  input: state,
).result()
```

> [!WARNING]
> The Workflow ID is deterministic. Asking for the same state or coordinates while the first
> Workflow is still running fails with a Workflow already started error. Once the Workflow closes
> you can ask again.

### Calling the NWS API from a Workflow

The Workflow code stays deterministic by moving the network call into an Activity. `GetForecast`
chains two calls to the same Activity, using the URL from the first response for the second:

```swift
let pointsData = try await context.executeActivity(
  WeatherActivities.Activities.MakeNWSRequest.self,
  options: .init(
    scheduleToCloseTimeout: .seconds(40),
    retryPolicy: .default,
  ),
  input: pointsURL,
)
```

The Workflow navigates the decoded `JSONValue` with pattern matching, so a missing `properties` or
`forecast` key falls through to a plain-text message instead of a crash.

> [!NOTE]
> The retry policy has no attempt limit, so a transport failure retries until the 40-second
> schedule-to-close timeout expires. A non-200 response does not retry. The Activity returns `nil`
> for it, which the Workflow reports as missing data.

## Development

```bash
swift build
swift test
```
