#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "12.3. Multi-Threaded Execution")

Lean includes primitives for parallel and concurrent programs, described using tasks. The Lean runtime system includes a task manager that assigns hardware resources to tasks. Along with the API for defining tasks, this is described in detail in the #cross-link("/chapters/22-io/11-concurrency.typ")[section on multi-threaded programs].
