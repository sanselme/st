# `quickstart`

A quickstart that runs a worker and starts one workflow in the same process.

## Features

- `quickstart`: a greeting workflow.

## Prerequisites

- Swift 6.4 or later.
- The Temporal CLI (`brew install temporal`), for a local development server.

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
swift run quickstart
```

It prints `Hello, Max!` and exits.

## Development

```bash
swift build
swift test
```
