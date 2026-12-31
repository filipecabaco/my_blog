# How I let Claude or Cursor test a web app and find the bug
tags: applications

Give Claude or Cursor a page to test and have it read the console and network before it touches the code. Here is one full run, with the real errors.

I build [Vitro](https://vitro.run), an app that lets an AI assistant open a web page, use it, and read what went wrong. For this post, Claude tested a small demo shop with one bug planted in its checkout. The errors and replies below are copied from that run. I shortened the JSON.

## The symptom

You type an email, press **Place order**, and the page says "Ordering" forever. It shows no error message. Someone reporting this would write "checkout is stuck", which doesn't tell you where to look.

## Setup

Vitro runs on Apple silicon Macs and on Linux. Install it, then ask it for the line that connects your assistant:

```bash
curl -fsSL https://vitro.run/install.sh | sh
vitro mcp install
```

The [getting started guide](https://vitro.run/docs/getting-started) has the steps for Claude Code, Cursor and other clients.

## The prompt

For this run Claude used Vitro's command line, one command at a time. In Claude Code or Cursor you can ask for the same steps like this:

```text
Use vitro to test http://localhost:4555/checkout.
Fill in the email with ada@example.com and place the order.
If it doesn't finish, read the errors and the failed requests,
including the response body, before you open any code.
Tell me the cause and show me the evidence. Don't fix it yet.
```

The last two sentences matter most. Without them, an assistant can go straight to the source and guess. A guess that sounds right is harder to spot than one that sounds wrong.

## What the page said

After the click, `get_errors` returned two entries:

```text
Failed to load resource: the server responded with a status of 500
(Internal Server Error)
  http://localhost:4555/api/orders

TypeError: Cannot read properties of undefined (reading 'id')
  at showReceipt (app.js:17:73)
```

The second one is the trap. It names a file and a line, so it looks like the bug. You could add a check for a missing order, the error would go away, and checkout would still be broken.

The first one is the lead. `list_network_requests`, filtered to 5xx, found a single request: `POST /api/orders`, status 500. Its response body, from `get_network_request`, named the cause:

```json
{"error":"KeyError: key \"total_cents\" not found in order params"}
```

The server wants `total_cents`. The page sends something else.

## The fix

One line in the page's script:

```diff
- body: JSON.stringify({ email: event.target.email.value, total: 49.0 }),
+ body: JSON.stringify({ email: event.target.email.value, total_cents: 4900 }),
```

The name was wrong and so was the unit. Renaming the field and leaving 49.0 would have replaced a crash with a kettle sold for 49 cents.

## Check it the same way

The fix isn't done until the same steps pass. Claude loaded the page again, filled in the email, placed the order, and checked for the text a customer would see:

```json
{"check": "text_present", "expected": "Order ord_1 placed", "ok": true}
```

A prompt for that part:

```text
Fix it, then repeat the same steps in vitro.
It passes when the page says the order was placed.
```

## The replay

Vitro can export a session as one HTML file with the steps, the screens, the console and the network. This is the top of the Markdown version from this run, exported at the point where the errors had been read:

```text
7 tool calls (0 failed) · 2 errors · 0 warnings · 15 requests (1 failed)

1. new_page (url: http://localhost:4555/checkout)
2. snapshot
3. fill (text: •••)
4. click
5. list_pages
6. screenshot
7. get_errors
```

The typed email is hidden in the export. You can attach the file to a ticket, and whoever picks it up sees what happened instead of a description of it.

## What this doesn't show

The bug was planted, the app is tiny, and the server's error named the missing key. Real servers often answer 500 with nothing useful in the body, and then you need the server log too.

Vitro also shows what came back from a request but not what the page sent. Here the response was enough. When it isn't, Playwright MCP and Chrome DevTools MCP both show the request body. I put [the three side by side](https://vitro.run/compare), including the jobs where Vitro costs more.

The order of the steps is worth keeping whichever tool you use: reproduce it, read the errors, open the failed request, and only then the code.
