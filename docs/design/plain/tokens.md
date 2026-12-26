# Tokens of Plain

It changes together with the stylesheet.

## Tokens

A column between the first and the last is a theme, titled with its selector in the stylesheet. With two themes there is a second one, `.dark`; an empty cell means that this theme does not set the token again.

| Token                    | `:root`              | Used for                                                        |
| ------------------------ | -------------------- | --------------------------------------------------------------- |
| `--background`           | `#ffffff`            | x                                                               |
| `--foreground`           | `#171717`            | x                                                               |
| `--card`                 | `#ffffff`            | x                                                               |
| `--card-foreground`      | `#171717`            | x                                                               |
| `--popover`              | `#ffffff`            | x                                                               |
| `--popover-foreground`   | `#171717`            | x                                                               |
| `--primary`              | `#1d4ed8`            | x                                                               |
| `--primary-foreground`   | `#ffffff`            | x                                                               |
| `--secondary`            | `#f5f5f5`            | x                                                               |
| `--secondary-foreground` | `#171717`            | x                                                               |
| `--muted`                | `#f5f5f5`            | x                                                               |
| `--muted-foreground`     | `#525252`            | x                                                               |
| `--accent`               | `#e5edff`            | x                                                               |
| `--accent-foreground`    | `#171717`            | x                                                               |
| `--destructive`          | `oklch(0.5 0.19 27)` | x                                                               |
| `--border`               | `#e5e5e5`            | x                                                               |
| `--input`                | `#737373`            | x                                                               |
| `--ring`                 | `#1d4ed8`            | x                                                               |
| `--radius`               | `0.5rem`             | the corners; the smaller and larger ones are worked out from it |

## Pairs

Every pair that somebody has to tell apart. At least 4.5 for text, 3 for large text (24 px, or 19 px in bold), the edge of a control, the focus and signs that carry a meaning. Under each theme stands what was measured.

| Front                    | Back           | Used for | At least | `:root` |
| ------------------------ | -------------- | -------- | -------- | ------- |
| `--foreground`           | `--background` | x        | 4.5      | 17.9    |
| `--card-foreground`      | `--card`       | x        | 4.5      | 17.9    |
| `--popover-foreground`   | `--popover`    | x        | 4.5      | 17.9    |
| `--primary-foreground`   | `--primary`    | x        | 4.5      | 6.7     |
| `--secondary-foreground` | `--secondary`  | x        | 4.5      | 16.4    |
| `--muted-foreground`     | `--background` | x        | 4.5      | 7.8     |
| `--muted-foreground`     | `--muted`      | x        | 4.5      | 7.2     |
| `--accent-foreground`    | `--accent`     | x        | 4.5      | 15.3    |
| `--input`                | `--background` | x        | 3        | 4.7     |
| `--ring`                 | `--background` | x        | 3        | 6.7     |

## The rest

- **Type:** the system's own face, 16 px with a line height of 1.5, in 400 and 500
- **Spacing, corners, shadows:** steps of 4 px; 8 px corners on buttons; no shadows
- **Motion:** nothing moves
