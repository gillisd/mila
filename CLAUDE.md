# MILA

mila is a grab bag full of various ruby tools that my company and I find ourselves frequently reimplementing. Now there
is a home from them

## RULES

1. Naming should always be your #1 priority
2. Methods that take argument(s) should never be named as a noun unless their is a preceding verb or preposition
3. Methods should never take more than 1 positional argument, unless it is idiomatic, e.g. `system *cmd_args`
4. Class names should never end in the letter S or be named in plural
5. Class names should never end in er/or. If present, this is a serious sign that the model is not thought through
6. Prefer delegation and layering over threading args through many methods
7. No comments in tests or specs.
8. One assertion per test
9. Leaky abstractions are unacceptable abstractions
10. No rewriting history, amending commits, force pushes, destructive rebasing unless explicitly told to do so by David
