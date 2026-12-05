# Events

## Author

All events are attributed to an author. The author is the person or system
that created the Event.

Each type of user defines some `event_author_params` that are persisted when
an Event is created. If the `Events::Record` service is called without an
author being set, an `InvalidAuthor` error is raised.

We rely on `Current.author` to determine the author, which is implicit.

Each entrypoint to creating an Event should ensure `Current.author` is set in
order to avoid errors.

These are:
* Controllers
* Background jobs
* Rake tasks
* Console

### Controllers

This is most straightforward, since the `Current.author` is set once for each
request. So long as there is an authenticated user, the author will be set.

If we want to create events as a result of unauthenticated requests, then
we need to set the author explicitly. For example, see
`SessionsController#create` where we set the author once the user is
authenticated.

### Background jobs
