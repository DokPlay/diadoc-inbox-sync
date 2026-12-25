[Русская версия](README.ru.md)

# Diadoc Inbox Sync

Read one mailbox page in order and return the events to save, the replay count and a resume cursor.

```mermaid
flowchart TD
    A["Ordered page"] --> B["Check event and document keys"]
    B --> C{"Consistent?"}
    C -->|Yes| D["Accept or skip replay"]
    C -->|No| E["Stop at last safe cursor"]
    classDef source fill:#e0f2fe,stroke:#0284c7,color:#0c4a6e
    classDef check fill:#fef3c7,stroke:#d97706,color:#78350f
    classDef passed fill:#dcfce7,stroke:#16a34a,color:#14532d
    classDef review fill:#ffe4e6,stroke:#e11d48,color:#881337
    class A,B source
    class C check
    class D passed
    class E review
```

## Server-side example

Pass an ordered array of entries and a map from committed event IDs to document IDs. Cursor tokens are opaque strings. New events for the same document are accepted. A blank field yields `IncompleteEvent`. A reused event ID pointing to another document yields `ConflictingEvent`. Both stop the scan before the faulty entry.

```bsl
Known = New Map;
Known.Insert("e1", "D7");
Batch = New Array;
Fields = "EventKey, DocKey, CursorToken";
Batch.Add(New Structure(Fields, "e1", "D7", "c1"));
Batch.Add(New Structure(Fields, "e2", "D7", "c2"));
Batch.Add(New Structure(Fields, "e2", "D9", "c3"));
Plan = DiadocInboxSync.PlanPage(Batch, Known, "c0");
```

**Expected result** — `Plan.Accepted` contains only `e2` for `D7`. `Skipped = 1`, `NextCursor = "c2"`, `Issue = "ConflictingEvent"`.

## Run in 1C:Enterprise 8.3.27.1989

1. Create an empty sandbox infobase without a standard configuration. In Designer, add a common module named `DiadocInboxSync`.
2. Enable **Server** and, for the client test entry point, **Server call**. Disable **Global**, client contexts, **External connection**, **Privileged** and return value reuse.
3. Paste [the module source](src/Module.bsl) into the common module. In the managed application module, create the startup event handler (`OnStart`) and insert the following line in its body.

```bsl
Message(String(DiadocInboxSync.RunTests()));
```

4. Update the database configuration and start 1C:Enterprise. A successful run displays **6**. The first failed check raises an exception.

For server-only use, remove the startup test call and disable **Server call**.

## Scope

This standalone demo uses fictional normalized data. It makes no Diadoc API requests or database writes. The caller must commit accepted events and the cursor together, then resolve the conflict before retrying. The input map is unchanged. The accepted array refers to the original entries.

[MIT License](LICENSE)
