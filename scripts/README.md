# Scripts

Reusable CLI workflows for MCP operations.

## Usage

```bash
# Run a script with the MCP harness
uv run python -m runtime.harness scripts/your_script.py --arg value
```

## Creating Scripts

1. Create a Python file with argparse for CLI arguments
2. Import tools from `servers/` (after running `uv run mcp-generate`)
3. Use async/await for MCP calls

## Example Script Template

```python
"""
USAGE: uv run python -m runtime.harness scripts/example.py --url "https://example.com"

Describe what this script does.
"""

import argparse
from servers.your_server import your_tool

async def main(args):
    result = await your_tool(url=args.url)
    return result

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--url", required=True, help="URL to process")
    args = parser.parse_args()

    # The harness handles asyncio.run()
    import asyncio
    asyncio.run(main(args))
```

## Guidelines

- Keep scripts focused on a single workflow
- Use argparse for all parameters (not hardcoded values)
- Include USAGE docstring at top of file
- Return data for LLM processing, not just print output
