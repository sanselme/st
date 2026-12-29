# ``litellm_hello_world``

AI Cookbook: a Workflow calls an LLM through LiteLLM from an Activity, and Temporal
owns every retry. The sample asks Gemini for a haiku, and the same code works with any model that
LiteLLM supports.

## Features

- ``litellm_hello_world``: a `worker` subcommand (the default) that hosts ``HelloWorldWorkflow`` and
  `LiteLLMActivities`, and a `client` subcommand that runs the Workflow and prints the result.
- Hello World Workflow: ``HelloWorldWorkflow`` sends a system prompt (`You only respond in haikus.`)
  and the user's message to the model, then returns the text of the reply. It fails with an
  `ApplicationError` when the reply has no text content.
- LLM Activity: `LiteLLMActivities.create` wraps `LiteLLMClient.chat`, so the network call stays out
  of the deterministic Workflow code and is recorded in the Workflow's history.
- Retries owned by Temporal: the worker builds the `LiteLLMClient` with `maxRetries: 0`, so a failed
  call is retried by the Activity's retry policy rather than twice over.
- Error classification: `create` marks `unknownModelAlias`, `invalidRequest`, `decoding` and
  `cancelled` as non-retryable. A transport failure is retryable only for the status codes 408, 409,
  429, 500, 502, 503 and 504, so a bad key or an unknown model fails fast. Provider errors are
  retried.

## Prerequisites

- Swift 6.4 or later.
- The Temporal CLI (`brew install temporal`), for a local development server.
- A Gemini API key. The worker refuses to start without one.

## Installation

```bash
git clone https://github.com/sanselme/st.git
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
swift run litellm-hello-world worker --gemini-api-key "${GEMINI_API_KEY}"
```

Run the Workflow from a third terminal and wait for the haiku:

```bash
swift run litellm-hello-world client
```

The client submits ``HelloWorldWorkflow`` with the message `Tell me about recursion in programming.`
and prints `Result: …` when the Workflow completes. To pick a different model, pass
`--gemini-model`:

```bash
swift run litellm-hello-world worker --gemini-api-key "${GEMINI_API_KEY}" --gemini-model gemini-3.5-flash-lite
```

> [!IMPORTANT]
> The worker needs the API key, but the client does not. Both commands read `--gemini-model`, and the
> client sends its value as the Workflow input, so the model is chosen by whoever starts the
> Workflow. Make sure the worker's model alias matches, or the Activity fails with a non-retryable
> `unknownModelAlias` error.

### Models

The model is the bare name, such as `gemini-3.5-flash-lite`. When no model is set it falls back
to `GeminiOptions.defaultModel`.

LiteLLM routes by model alias, so moving to another provider means registering that provider's alias
in the `models` dictionary in `Worker.swift` and passing its name as the model. The Workflow does not
change.

### Workflow and Activity

``HelloWorldWorkflow`` runs one Activity with a 30-second schedule-to-close timeout, including
queueing and all retry attempts. The Activity input is a `LiteLLMRequest`, which carries the model
and messages plus optional `temperature`, `maxTokens` and `responseFormat` settings.

```swift
let response = try await context.executeActivity(
  LiteLLMActivities.Activities.Create.self,
  options: .init(scheduleToCloseTimeout: .seconds(30)),
  input: .init(model: input.model, messages: messages),
)
```

> [!WARNING]
> `LiteLLMRequest` also declares `timeout` and `extraOptions`, but `create` does not forward them to
> `LiteLLMClient.chat`. Setting either has no effect until the Activity passes them on.

## Development

```bash
swift build
swift test
```
