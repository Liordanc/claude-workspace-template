# Samples

Store schema examples and sample data here for offline testing.

## Suggested Structure

```
samples/
├── leads/
│   ├── lead-schema.md      # Expected columns, types
│   └── sample-leads.csv    # 5-10 fake records
├── api-responses/
│   └── example-response.json
└── configs/
    └── example-config.json
```

## Guidelines

- Use fake/synthetic data, not real client data
- Include schema documentation for each sample type
- Keep samples minimal (5-10 records max)
