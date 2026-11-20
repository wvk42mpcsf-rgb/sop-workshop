# v1275 source pack 35

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0408-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/pkg/Promise.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b9534243c038d7b19c7e1582b4e2c3cd9c29f13db5e52e208ce8956ba73a94d8`.

````lua
--[[
MIT License

Copyright (c) 2019 Eryn L. K.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

--[[
	An implementation of Promises similar to Promise/A+.
]]

local ERROR_NON_PROMISE_IN_LIST = "Non-promise value passed into %s at index %s"
local ERROR_NON_LIST = "Please pass a list of promises to %s"
local ERROR_NON_FUNCTION = "Please pass a handler function to %s!"
local MODE_KEY_METATABLE = { __mode = "k" }

local function isCallable(value)
  if type(value) == "function" then
    return true
  end

  if type(value) == "table" then
    local metatable = getmetatable(value)
    if metatable and type(rawget(metatable, "__call")) == "function" then
      return true
    end
  end

  return false
end

--[[
	Creates an enum dictionary with some metamethods to prevent common mistakes.
]]
local function makeEnum(enumName, members)
  local enum = {}

  for _, memberName in ipairs(members) do
    enum[memberName] = memberName
  end

  return setmetatable(enum, {
    __index = function(_, k)
      error(string.format("%s is not in %s!", k, enumName), 2)
    end,
    __newindex = function()
      error(string.format("Creating new members in %s is not allowed!", enumName), 2)
    end,
  })
end

--[=[
	An object to represent runtime errors that occur during execution.
	Promises that experience an error like this will be rejected with
	an instance of this object.

	@class Error
]=]
local Error
do
  Error = {
    Kind = makeEnum("Promise.Error.Kind", {
      "ExecutionError",
      "AlreadyCancelled",
      "NotResolvedInTime",
      "TimedOut",
    }),
  }
  Error.__index = Error

  function Error.new(options, parent)
    options = options or {}
    return setmetatable({
      error = tostring(options.error) or "[This error has no error text.]",
      trace = options.trace,
      context = options.context,
      kind = options.kind,
      parent = parent,
      createdTick = os.clock(),
      createdTrace = debug.traceback(),
    }, Error)
  end

  function Error.is(anything)
    if type(anything) == "table" then
      local metatable = getmetatable(anything)

      if type(metatable) == "table" then
        return rawget(anything, "error") ~= nil and type(rawget(metatable, "extend")) == "function"
      end
    end

    return false
  end

  function Error.isKind(anything, kind)
    assert(kind ~= nil, "Argument #2 to Promise.Error.isKind must not be nil")

    return Error.is(anything) and anything.kind == kind
  end

  function Error:extend(options)
    options = options or {}

    options.kind = options.kind or self.kind

    return Error.new(options, self)
  end

  function Error:getErrorChain()
    local runtimeErrors = { self }

    while runtimeErrors[#runtimeErrors].parent do
      table.insert(runtimeErrors, runtimeErrors[#runtimeErrors].parent)
    end

    return runtimeErrors
  end

  function Error:__tostring()
    local errorStrings = {
      string.format("-- Promise.Error(%s) --", self.kind or "?"),
    }

    for _, runtimeError in ipairs(self:getErrorChain()) do
      table.insert(
        errorStrings,
        table.concat({
          runtimeError.trace or runtimeError.error,
          runtimeError.context,
        }, "\n")
      )
    end

    return table.concat(errorStrings, "\n")
  end
end

--[[
	Packs a number of arguments into a table and returns its length.

	Used to cajole varargs without dropping sparse values.
]]
local function pack(...)
  return select("#", ...), { ... }
end

--[[
	Returns first value (success), and packs all following values.
]]
local function packResult(success, ...)
  return success, select("#", ...), { ... }
end

local function makeErrorHandler(traceback)
  assert(traceback ~= nil, "traceback is nil")

  return function(err)
    -- If the error object is already a table, forward it directly.
    -- Should we extend the error here and add our own trace?

    if type(err) == "table" then
      return err
    end

    return Error.new({
      error = err,
      kind = Error.Kind.ExecutionError,
      trace = debug.traceback(tostring(err), 2),
      context = "Promise created at:\n\n" .. traceback,
    })
  end
end

--[[
	Calls a Promise executor with error handling.
]]
local function runExecutor(traceback, callback, ...)
  return packResult(xpcall(callback, makeErrorHandler(traceback), ...))
end

--[[
	Creates a function that invokes a callback with correct error handling and
	resolution mechanisms.
]]
local function createAdvancer(traceback, callback, resolve, reject)
  return function(...)
    local ok, resultLength, result = runExecutor(traceback, callback, ...)

    if ok then
      resolve(unpack(result, 1, resultLength))
    else
      reject(result[1])
    end
  end
end

local function isEmpty(t)
  return next(t) == nil
end

--[=[
	An enum value used to represent the Promise's status.
	@interface Status
	@tag enum
	@within Promise
	.Started "Started" -- The Promise is executing, and not settled yet.
	.Resolved "Resolved" -- The Promise finished successfully.
	.Rejected "Rejected" -- The Promise was rejected.
	.Cancelled "Cancelled" -- The Promise was cancelled before it finished.
]=]
--[=[
	@prop Status Status
	@within Promise
	@readonly
	@tag enums
	A table containing all members of the `Status` enum, e.g., `Promise.Status.Resolved`.
]=]
--[=[
	A Promise is an object that represents a value that will exist in the future, but doesn't right now.
	Promises allow you to then attach callbacks that can run once the value becomes available (known as *resolving*),
	or if an error has occurred (known as *rejecting*).

	@class Promise
	@__index prototype
]=]
local Promise = {
  Error = Error,
  Status = makeEnum("Promise.Status", { "Started", "Resolved", "Rejected", "Cancelled" }),
  _getTime = os.clock,
  _timeEvent = game:GetService("RunService").Heartbeat,
  _unhandledRejectionCallbacks = {},
}
Promise.prototype = {}
Promise.__index = Promise.prototype

function Promise._new(traceback, callback, parent)
  if parent ~= nil and not Promise.is(parent) then
    error("Argument #2 to Promise.new must be a promise or nil", 2)
  end

  local self = {
    -- The executor thread.
    _thread = nil,

    -- Used to locate where a promise was created
    _source = traceback,

    _status = Promise.Status.Started,

    -- A table containing a list of all results, whether success or failure.
    -- Only valid if _status is set to something besides Started
    _values = nil,

    -- Lua doesn't like sparse arrays very much, so we explicitly store the
    -- length of _values to handle middle nils.
    _valuesLength = -1,

    -- Tracks if this Promise has no error observers..
    _unhandledRejection = true,

    -- Queues representing functions we should invoke when we update!
    _queuedResolve = {},
    _queuedReject = {},
    _queuedFinally = {},

    -- The function to run when/if this promise is cancelled.
    _cancellationHook = nil,

    -- The "parent" of this promise in a promise chain. Required for
    -- cancellation propagation upstream.
    _parent = parent,

    -- Consumers are Promises that have chained onto this one.
    -- We track them for cancellation propagation downstream.
    _consumers = setmetatable({}, MODE_KEY_METATABLE),
  }

  if parent and parent._status == Promise.Status.Started then
    parent._consumers[self] = true
  end

  setmetatable(self, Promise)

  local function resolve(...)
    self:_resolve(...)
  end

  local function reject(...)
    self:_reject(...)
  end

  local function onCancel(cancellationHook)
    if cancellationHook then
      if self._status == Promise.Status.Cancelled then
        cancellationHook()
      else
        self._cancellationHook = cancellationHook
      end
    end

    return self._status == Promise.Status.Cancelled
  end

  self._thread = coroutine.create(function()
    local ok, _, result = runExecutor(self._source, callback, resolve, reject, onCancel)

    if not ok then
      reject(result[1])
    end
  end)

  task.spawn(self._thread)

  return self
end

--[=[
	Construct a new Promise that will be resolved or rejected with the given callbacks.

	If you `resolve` with a Promise, it will be chained onto.

	You can safely yield within the executor function and it will not block the creating thread.

	```lua
	local myFunction()
		return Promise.new(function(resolve, reject, onCancel)
			wait(1)
			resolve("Hello world!")
		end)
	end

	myFunction():andThen(print)
	```

	You do not need to use `pcall` within a Promise. Errors that occur during execution will be caught and turned into a rejection automatically. If `error()` is called with a table, that table will be the rejection value. Otherwise, string errors will be converted into `Promise.Error(Promise.Error.Kind.ExecutionError)` objects for tracking debug information.

	You may register an optional cancellation hook by using the `onCancel` argument:

	* This should be used to abort any ongoing operations leading up to the promise being settled.
	* Call the `onCancel` function with a function callback as its only argument to set a hook which will in turn be called when/if the promise is cancelled.
	* `onCancel` returns `true` if the Promise was already cancelled when you called `onCancel`.
	* Calling `onCancel` with no argument will not override a previously set cancellation hook, but it will still return `true` if the Promise is currently cancelled.
	* You can set the cancellation hook at any time before resolving.
	* When a promise is cancelled, calls to `resolve` or `reject` will be ignored, regardless of if you set a cancellation hook or not.

	:::caution
	If the Promise is cancelled, the `executor` thread is closed with `coroutine.close` after the cancellation hook is called.

	You must perform any cleanup code in the cancellation hook: any time your executor yields, it **may never resume**.
	:::

	@param executor (resolve: (...: any) -> (), reject: (...: any) -> (), onCancel: (abortHandler?: () -> ()) -> boolean) -> ()
	@return Promise
]=]
function Promise.new(executor)
  return Promise._new(debug.traceback(nil, 2), executor)
end

function Promise:__tostring()
  return string.format("Promise(%s)", self._status)
end

--[=[
	The same as [Promise.new](/api/Promise#new), except execution begins after the next `Heartbeat` event.

	This is a spiritual replacement for `spawn`, but it does not suffer from the same [issues](https://eryn.io/gist/3db84579866c099cdd5bb2ff37947cec) as `spawn`.

	```lua
	local function waitForChild(instance, childName, timeout)
	  return Promise.defer(function(resolve, reject)
		local child = instance:WaitForChild(childName, timeout)

		;(child and resolve or reject)(child)
	  end)
	end
	```

	@param executor (resolve: (...: any) -> (), reject: (...: any) -> (), onCancel: (abortHandler?: () -> ()) -> boolean) -> ()
	@return Promise
]=]
function Promise.defer(executor)
  local traceback = debug.traceback(nil, 2)
  local promise
  promise = Promise._new(traceback, function(resolve, reject, onCancel)
    task.defer(function()
      local ok, _, result = runExecutor(traceback, executor, resolve, reject, onCancel)

      if not ok then
        reject(result[1])
      end
    end)
  end)

  return promise
end

-- Backwards compatibility
Promise.async = Promise.defer

--[=[
	Creates an immediately resolved Promise with the given value.

	```lua
	-- Example using Promise.resolve to deliver cached values:
	function getSomething(name)
		if cache[name] then
			return Promise.resolve(cache[name])
		else
			return Promise.new(function(resolve, reject)
				local thing = getTheThing()
				cache[name] = thing

				resolve(thing)
			end)
		end
	end
	```

	@param ... any
	@return Promise<...any>
]=]
function Promise.resolve(...)
  local length, values = pack(...)
  return Promise._new(debug.traceback(nil, 2), function(resolve)
    resolve(unpack(values, 1, length))
  end)
end

--[=[
	Creates an immediately rejected Promise with the given value.

	:::caution
	Something needs to consume this rejection (i.e. `:catch()` it), otherwise it will emit an unhandled Promise rejection warning on the next frame. Thus, you should not create and store rejected Promises for later use. Only create them on-demand as needed.
	:::

	@param ... any
	@return Promise<...any>
]=]
function Promise.reject(...)
  local length, values = pack(...)
  return Promise._new(debug.traceback(nil, 2), function(_, reject)
    reject(unpack(values, 1, length))
  end)
end

--[[
	Runs a non-promise-returning function as a Promise with the
  given arguments.
]]
function Promise._try(traceback, callback, ...)
  local valuesLength, values = pack(...)

  return Promise._new(traceback, function(resolve)
    resolve(callback(unpack(values, 1, valuesLength)))
  end)
end

--[=[
	Begins a Promise chain, calling a function and returning a Promise resolving with its return value. If the function errors, the returned Promise will be rejected with the error. You can safely yield within the Promise.try callback.

	:::info
	`Promise.try` is similar to [Promise.promisify](#promisify), except the callback is invoked immediately instead of returning a new function.
	:::

	```lua
	Promise.try(function()
		return math.random(1, 2) == 1 and "ok" or error("Oh an error!")
	end)
		:andThen(function(text)
			print(text)
		end)
		:catch(function(err)
			warn("Something went wrong")
		end)
	```

	@param callback (...: T...) -> ...any
	@param ... T... -- Additional arguments passed to `callback`
	@return Promise
]=]
function Promise.try(callback, ...)
  return Promise._try(debug.traceback(nil, 2), callback, ...)
end

--[[
	Returns a new promise that:
		* is resolved when all input promises resolve
		* is rejected if ANY input promises reject
]]
function Promise._all(traceback, promises, amount)
  if type(promises) ~= "table" then
    error(string.format(ERROR_NON_LIST, "Promise.all"), 3)
  end

  -- We need to check that each value is a promise here so that we can produce
  -- a proper error rather than a rejected promise with our error.
  for i, promise in pairs(promises) do
    if not Promise.is(promise) then
      error(string.format(ERROR_NON_PROMISE_IN_LIST, "Promise.all", tostring(i)), 3)
    end
  end

  -- If there are no values then return an already resolved promise.
  if #promises == 0 or amount == 0 then
    return Promise.resolve({})
  end

  return Promise._new(traceback, function(resolve, reject, onCancel)
    -- An array to contain our resolved values from the given promises.
    local resolvedValues = {}
    local newPromises = {}

    -- Keep a count of resolved promises because just checking the resolved
    -- values length wouldn't account for promises that resolve with nil.
    local resolvedCount = 0
    local rejectedCount = 0
    local done = false

    local function cancel()
      for _, promise in ipairs(newPromises) do
        promise:cancel()
      end
    end

    -- Called when a single value is resolved and resolves if all are done.
    local function resolveOne(i, ...)
      if done then
        return
      end

      resolvedCount = resolvedCount + 1

      if amount == nil then
        resolvedValues[i] = ...
      else
        resolvedValues[resolvedCount] = ...
      end

      if resolvedCount >= (amount or #promises) then
        done = true
        resolve(resolvedValues)
        cancel()
      end
    end

    onCancel(cancel)

    -- We can assume the values inside `promises` are all promises since we
    -- checked above.
    for i, promise in ipairs(promises) do
      newPromises[i] = promise:andThen(function(...)
        resolveOne(i, ...)
      end, function(...)
        rejectedCount = rejectedCount + 1

        if amount == nil or #promises - rejectedCount < amount then
          cancel()
          done = true

          reject(...)
        end
      end)
    end

    if done then
      cancel()
    end
  end)
end

--[=[
	Accepts an array of Promises and returns a new promise that:
	* is resolved after all input promises resolve.
	* is rejected if *any* input promises reject.

	:::info
	Only the first return value from each promise will be present in the resulting array.
	:::

	After any input Promise rejects, all other input Promises that are still pending will be cancelled if they have no other consumers.

	```lua
	local promises = {
		returnsAPromise("example 1"),
		returnsAPromise("example 2"),
		returnsAPromise("example 3"),
	}

	return Promise.all(promises)
	```

	@param promises {Promise<T>}
	@return Promise<{T}>
]=]
function Promise.all(promises)
  return Promise._all(debug.traceback(nil, 2), promises)
end

--[=[
	Folds an array of values or promises into a single value. The array is traversed sequentially.

	The reducer function can return a promise or value directly. Each iteration receives the resolved value from the previous, and the first receives your defined initial value.

	The folding will stop at the first rejection encountered.
	```lua
	local basket = {"blueberry", "melon", "pear", "melon"}
	Promise.fold(basket, function(cost, fruit)
		if fruit == "blueberry" then
			return cost -- blueberries are free!
		else
			-- call a function that returns a promise with the fruit price
			return fetchPrice(fruit):andThen(function(fruitCost)
				return cost + fruitCost
			end)
		end
	end, 0)
	```

	@since v3.1.0
	@param list {T | Promise<T>}
	@param reducer (accumulator: U, value: T, index: number) -> U | Promise<U>
	@param initialValue U
]=]
function Promise.fold(list, reducer, initialValue)
  assert(type(list) == "table", "Bad argument #1 to Promise.fold: must be a table")
  assert(isCallable(reducer), "Bad argument #2 to Promise.fold: must be a function")

  local accumulator = Promise.resolve(initialValue)
  return Promise.each(list, function(resolvedElement, i)
    accumulator = accumulator:andThen(function(previousValueResolved)
      return reducer(previousValueResolved, resolvedElement, i)
    end)
  end):andThen(function()
    return accumulator
  end)
end

--[=[
	Accepts an array of Promises and returns a Promise that is resolved as soon as `count` Promises are resolved from the input array. The resolved array values are in the order that the Promises resolved in. When this Promise resolves, all other pending Promises are cancelled if they have no other consumers.

	`count` 0 results in an empty array. The resultant array will never have more than `count` elements.

	```lua
	local promises = {
		returnsAPromise("example 1"),
		returnsAPromise("example 2"),
		returnsAPromise("example 3"),
	}

	return Promise.some(promises, 2) -- Only resolves with first 2 promises to resolve
	```

	@param promises {Promise<T>}
	@param count number
	@return Promise<{T}>
]=]
function Promise.some(promises, count)
  assert(type(count) == "number", "Bad argument #2 to Promise.some: must be a number")

  return Promise._all(debug.traceback(nil, 2), promises, count)
end

--[=[
	Accepts an array of Promises and returns a Promise that is resolved as soon as *any* of the input Promises resolves. It will reject only if *all* input Promises reject. As soon as one Promises resolves, all other pending Promises are cancelled if they have no other consumers.

	Resolves directly with the value of the first resolved Promise. This is essentially [[Promise.some]] with `1` count, except the Promise resolves with the value directly instead of an array with one element.

	```lua
	local promises = {
		returnsAPromise("example 1"),
		returnsAPromise("example 2"),
		returnsAPromise("example 3"),
	}

	return Promise.any(promises) -- Resolves with first value to resolve (only rejects if all 3 rejected)
	```

	@param promises {Promise<T>}
	@return Promise<T>
]=]
function Promise.any(promises)
  return Promise._all(debug.traceback(nil, 2), promises, 1):andThen(function(values)
    return values[1]
  end)
end

--[=[
	Accepts an array of Promises and returns a new Promise that resolves with an array of in-place Statuses when all input Promises have settled. This is equivalent to mapping `promise:finally` over the array of Promises.

	```lua
	local promises = {
		returnsAPromise("example 1"),
		returnsAPromise("example 2"),
		returnsAPromise("example 3"),
	}

	return Promise.allSettled(promises)
	```

	@param promises {Promise<T>}
	@return Promise<{Status}>
]=]
function Promise.allSettled(promises)
  if type(promises) ~= "table" then
    error(string.format(ERROR_NON_LIST, "Promise.allSettled"), 2)
  end

  -- We need to check that each value is a promise here so that we can produce
  -- a proper error rather than a rejected promise with our error.
  for i, promise in pairs(promises) do
    if not Promise.is(promise) then
      error(string.format(ERROR_NON_PROMISE_IN_LIST, "Promise.allSettled", tostring(i)), 2)
    end
  end

  -- If there are no values then return an already resolved promise.
  if #promises == 0 then
    return Promise.resolve({})
  end

  return Promise._new(debug.traceback(nil, 2), function(resolve, _, onCancel)
    -- An array to contain our resolved values from the given promises.
    local fates = {}
    local newPromises = {}

    -- Keep a count of resolved promises because just checking the resolved
    -- values length wouldn't account for promises that resolve with nil.
    local finishedCount = 0

    -- Called when a single value is resolved and resolves if all are done.
    local function resolveOne(i, ...)
      finishedCount = finishedCount + 1

      fates[i] = ...

      if finishedCount >= #promises then
        resolve(fates)
      end
    end

    onCancel(function()
      for _, promise in ipairs(newPromises) do
        promise:cancel()
      end
    end)

    -- We can assume the values inside `promises` are all promises since we
    -- checked above.
    for i, promise in ipairs(promises) do
      newPromises[i] = promise:finally(function(...)
        resolveOne(i, ...)
      end)
    end
  end)
end

--[=[
	Accepts an array of Promises and returns a new promise that is resolved or rejected as soon as any Promise in the array resolves or rejects.

	:::warning
	If the first Promise to settle from the array settles with a rejection, the resulting Promise from `race` will reject.

	If you instead want to tolerate rejections, and only care about at least one Promise resolving, you should use [Promise.any](#any) or [Promise.some](#some) instead.
	:::

	All other Promises that don't win the race will be cancelled if they have no other consumers.

	```lua
	local promises = {
		returnsAPromise("example 1"),
		returnsAPromise("example 2"),
		returnsAPromise("example 3"),
	}

	return Promise.race(promises) -- Only returns 1st value to resolve or reject
	```

	@param promises {Promise<T>}
	@return Promise<T>
]=]
function Promise.race(promises)
  assert(type(promises) == "table", string.format(ERROR_NON_LIST, "Promise.race"))

  for i, promise in pairs(promises) do
    assert(Promise.is(promise), string.format(ERROR_NON_PROMISE_IN_LIST, "Promise.race", tostring(i)))
  end

  return Promise._new(debug.traceback(nil, 2), function(resolve, reject, onCancel)
    local newPromises = {}
    local finished = false

    local function cancel()
      for _, promise in ipairs(newPromises) do
        promise:cancel()
      end
    end

    local function finalize(callback)
      return function(...)
        cancel()
        finished = true
        return callback(...)
      end
    end

    if onCancel(finalize(reject)) then
      return
    end

    for i, promise in ipairs(promises) do
      newPromises[i] = promise:andThen(finalize(resolve), finalize(reject))
    end

    if finished then
      cancel()
    end
  end)
end

--[=[
	Iterates serially over the given an array of values, calling the predicate callback on each value before continuing.

	If the predicate returns a Promise, we wait for that Promise to resolve before moving on to the next item
	in the array.

	:::info
	`Promise.each` is similar to `Promise.all`, except the Promises are ran in order instead of all at once.

	But because Promises are eager, by the time they are created, they're already running. Thus, we need a way to defer creation of each Promise until a later time.

	The predicate function exists as a way for us to operate on our data instead of creating a new closure for each Promise. If you would prefer, you can pass in an array of functions, and in the predicate, call the function and return its return value.
	:::

	```lua
	Promise.each({
		"foo",
		"bar",
		"baz",
		"qux"
	}, function(value, index)
		return Promise.delay(1):andThen(function()
		print(("%d) Got %s!"):format(index, value))
		end)
	end)

	--[[
		(1 second passes)
		> 1) Got foo!
		(1 second passes)
		> 2) Got bar!
		(1 second passes)
		> 3) Got baz!
		(1 second passes)
		> 4) Got qux!
	]]
	```

	If the Promise a predicate returns rejects, the Promise from `Promise.each` is also rejected with the same value.

	If the array of values contains a Promise, when we get to that point in the list, we wait for the Promise to resolve before calling the predicate with the value.

	If a Promise in the array of values is already Rejected when `Promise.each` is called, `Promise.each` rejects with that value immediately (the predicate callback will never be called even once). If a Promise in the list is already Cancelled when `Promise.each` is called, `Promise.each` rejects with `Promise.Error(Promise.Error.Kind.AlreadyCancelled`). If a Promise in the array of values is Started at first, but later rejects, `Promise.each` will reject with that value and iteration will not continue once iteration encounters that value.

	Returns a Promise containing an array of the returned/resolved values from the predicate for each item in the array of values.

	If this Promise returned from `Promise.each` rejects or is cancelled for any reason, the following are true:
	- Iteration will not continue.
	- Any Promises within the array of values will now be cancelled if they have no other consumers.
	- The Promise returned from the currently active predicate will be cancelled if it hasn't resolved yet.

	@since 3.0.0
	@param list {T | Promise<T>}
	@param predicate (value: T, index: number) -> U | Promise<U>
	@return Promise<{U}>
]=]
function Promise.each(list, predicate)
  assert(type(list) == "table", string.format(ERROR_NON_LIST, "Promise.each"))
  assert(isCallable(predicate), string.format(ERROR_NON_FUNCTION, "Promise.each"))

  return Promise._new(debug.traceback(nil, 2), function(resolve, reject, onCancel)
    local results = {}
    local promisesToCancel = {}

    local cancelled = false

    local function cancel()
      for _, promiseToCancel in ipairs(promisesToCancel) do
        promiseToCancel:cancel()
      end
    end

    onCancel(function()
      cancelled = true

      cancel()
    end)

    -- We need to preprocess the list of values and look for Promises.
    -- If we find some, we must register our andThen calls now, so that those Promises have a consumer
    -- from us registered. If we don't do this, those Promises might get cancelled by something else
    -- before we get to them in the series because it's not possible to tell that we plan to use it
    -- unless we indicate it here.

    local preprocessedList = {}

    for index, value in ipairs(list) do
      if Promise.is(value) then
        if value:getStatus() == Promise.Status.Cancelled then
          cancel()
          return reject(Error.new({
            error = "Promise is cancelled",
            kind = Error.Kind.AlreadyCancelled,
            context = string.format(
              "The Promise that was part of the array at index %d passed into Promise.each was already cancelled when Promise.each began.\n\nThat Promise was created at:\n\n%s",
              index,
              value._source
            ),
          }))
        elseif value:getStatus() == Promise.Status.Rejected then
          cancel()
          return reject(select(2, value:await()))
        end

        -- Chain a new Promise from this one so we only cancel ours
        local ourPromise = value:andThen(function(...)
          return ...
        end)

        table.insert(promisesToCancel, ourPromise)
        preprocessedList[index] = ourPromise
      else
        preprocessedList[index] = value
      end
    end

    for index, value in ipairs(preprocessedList) do
      if Promise.is(value) then
        local success
        success, value = value:await()

        if not success then
          cancel()
          return reject(value)
        end
      end

      if cancelled then
        return
      end

      local predicatePromise = Promise.resolve(predicate(value, index))

      table.insert(promisesToCancel, predicatePromise)

      local success, result = predicatePromise:await()

      if not success then
        cancel()
        return reject(result)
      end

      results[index] = result
    end

    resolve(results)
  end)
end

--[=[
	Checks whether the given object is a Promise via duck typing. This only checks if the object is a table and has an `andThen` method.

	@param object any
	@return boolean -- `true` if the given `object` is a Promise.
]=]
function Promise.is(object)
  if type(object) ~= "table" then
    return false
  end

  local objectMetatable = getmetatable(object)

  if objectMetatable == Promise then
    -- The Promise came from this library.
    return true
  elseif objectMetatable == nil then
    -- No metatable, but we should still chain onto tables with andThen methods
    return isCallable(object.andThen)
  elseif
    type(objectMetatable) == "table"
    and type(rawget(objectMetatable, "__index")) == "table"
    and isCallable(rawget(rawget(objectMetatable, "__index"), "andThen"))
  then
    -- Maybe this came from a different or older Promise library.
    return true
  end

  return false
end

--[=[
	Wraps a function that yields into one that returns a Promise.

	Any errors that occur while executing the function will be turned into rejections.

	:::info
	`Promise.promisify` is similar to [Promise.try](#try), except the callback is returned as a callable function instead of being invoked immediately.
	:::

	```lua
	local sleep = Promise.promisify(wait)

	sleep(1):andThen(print)
	```

	```lua
	local isPlayerInGroup = Promise.promisify(function(player, groupId)
		return player:IsInGroup(groupId)
	end)
	```

	@param callback (...: any) -> ...any
	@return (...: any) -> Promise
]=]
function Promise.promisify(callback)
  return function(...)
    return Promise._try(debug.traceback(nil, 2), callback, ...)
  end
end

--[=[
	Returns a Promise that resolves after `seconds` seconds have passed. The Promise resolves with the actual amount of time that was waited.

	This function is a wrapper around `task.delay`.

	:::warning
	Passing NaN, +Infinity, -Infinity, 0, or any other number less than the duration of a Heartbeat will cause the promise to resolve on the very next Heartbeat.
	:::

	```lua
		Promise.delay(5):andThenCall(print, "This prints after 5 seconds")
	```

	@function delay
	@within Promise
	@param seconds number
	@return Promise<number>
]=]
function Promise.delay(seconds)
  assert(type(seconds) == "number", "Bad argument #1 to Promise.delay, must be a number.")
  local startTime = Promise._getTime()
  return Promise._new(debug.traceback(nil, 2), function(resolve)
    task.delay(seconds, function()
      resolve(Promise._getTime() - startTime)
    end)
  end)
end

--[=[
	Returns a new Promise that resolves if the chained Promise resolves within `seconds` seconds, or rejects if execution time exceeds `seconds`. The chained Promise will be cancelled if the timeout is reached.

	Rejects with `rejectionValue` if it is non-nil. If a `rejectionValue` is not given, it will reject with a `Promise.Error(Promise.Error.Kind.TimedOut)`. This can be checked with [[Error.isKind]].

	```lua
	getSomething():timeout(5):andThen(function(something)
		-- got something and it only took at max 5 seconds
	end):catch(function(e)
		-- Either getting something failed or the time was exceeded.

		if Promise.Error.isKind(e, Promise.Error.Kind.TimedOut) then
			warn("Operation timed out!")
		else
			warn("Operation encountered an error!")
		end
	end)
	```

	Sugar for:

	```lua
	Promise.race({
		Promise.delay(seconds):andThen(function()
			return Promise.reject(
				rejectionValue == nil
				and Promise.Error.new({ kind = Promise.Error.Kind.TimedOut })
				or rejectionValue
			)
		end),
		promise
	})
	```

	@param seconds number
	@param rejectionValue? any -- The value to reject with if the timeout is reached
	@return Promise
]=]
function Promise.prototype:timeout(seconds, rejectionValue)
  local traceback = debug.traceback(nil, 2)

  return Promise.race({
    Promise.delay(seconds):andThen(function()
      return Promise.reject(rejectionValue == nil and Error.new({
        kind = Error.Kind.TimedOut,
        error = "Timed out",
        context = string.format("Timeout of %d seconds exceeded.\n:timeout() called at:\n\n%s", seconds, traceback),
      }) or rejectionValue)
    end),
    self,
  })
end

--[=[
	Returns the current Promise status.

	@return Status
]=]
function Promise.prototype:getStatus()
  return self._status
end

--[[
	Creates a new promise that receives the result of this promise.

	The given callbacks are invoked depending on that result.
]]
function Promise.prototype:_andThen(traceback, successHandler, failureHandler)
  self._unhandledRejection = false

  -- If we are already cancelled, we return a cancelled Promise
  if self._status == Promise.Status.Cancelled then
    local promise = Promise.new(function() end)
    promise:cancel()

    return promise
  end

  -- Create a new promise to follow this part of the chain
  return Promise._new(traceback, function(resolve, reject, onCancel)
    -- Our default callbacks just pass values onto the next promise.
    -- This lets success and failure cascade correctly!

    local successCallback = resolve
    if successHandler then
      successCallback = createAdvancer(traceback, successHandler, resolve, reject)
    end

    local failureCallback = reject
    if failureHandler then
      failureCallback = createAdvancer(traceback, failureHandler, resolve, reject)
    end

    if self._status == Promise.Status.Started then
      -- If we haven't resolved yet, put ourselves into the queue
      table.insert(self._queuedResolve, successCallback)
      table.insert(self._queuedReject, failureCallback)

      onCancel(function()
        -- These are guaranteed to exist because the cancellation handler is guaranteed to only
        -- be called at most once
        if self._status == Promise.Status.Started then
          table.remove(self._queuedResolve, table.find(self._queuedResolve, successCallback))
          table.remove(self._queuedReject, table.find(self._queuedReject, failureCallback))
        end
      end)
    elseif self._status == Promise.Status.Resolved then
      -- This promise has already resolved! Trigger success immediately.
      successCallback(unpack(self._values, 1, self._valuesLength))
    elseif self._status == Promise.Status.Rejected then
      -- This promise died a terrible death! Trigger failure immediately.
      failureCallback(unpack(self._values, 1, self._valuesLength))
    end
  end, self)
end

--[=[
	Chains onto an existing Promise and returns a new Promise.

	:::warning
	Within the failure handler, you should never assume that the rejection value is a string. Some rejections within the Promise library are represented by [[Error]] objects. If you want to treat it as a string for debugging, you should call `tostring` on it first.
	:::

	You can return a Promise from the success or failure handler and it will be chained onto.

	Calling `andThen` on a cancelled Promise returns a cancelled Promise.

	:::tip
	If the Promise returned by `andThen` is cancelled, `successHandler` and `failureHandler` will not run.

	To run code no matter what, use [Promise:finally].
	:::

	@param successHandler (...: any) -> ...any
	@param failureHandler? (...: any) -> ...any
	@return Promise<...any>
]=]
function Promise.prototype:andThen(successHandler, failureHandler)
  assert(successHandler == nil or isCallable(successHandler), string.format(ERROR_NON_FUNCTION, "Promise:andThen"))
  assert(failureHandler == nil or isCallable(failureHandler), string.format(ERROR_NON_FUNCTION, "Promise:andThen"))

  return self:_andThen(debug.traceback(nil, 2), successHandler, failureHandler)
end

--[=[
	Shorthand for `Promise:andThen(nil, failureHandler)`.

	Returns a Promise that resolves if the `failureHandler` worked without encountering an additional error.

	:::warning
	Within the failure handler, you should never assume that the rejection value is a string. Some rejections within the Promise library are represented by [[Error]] objects. If you want to treat it as a string for debugging, you should call `tostring` on it first.
	:::

	Calling `catch` on a cancelled Promise returns a cancelled Promise.

	:::tip
	If the Promise returned by `catch` is cancelled,  `failureHandler` will not run.

	To run code no matter what, use [Promise:finally].
	:::

	@param failureHandler (...: any) -> ...any
	@return Promise<...any>
]=]
function Promise.prototype:catch(failureHandler)
  assert(failureHandler == nil or isCallable(failureHandler), string.format(ERROR_NON_FUNCTION, "Promise:catch"))
  return self:_andThen(debug.traceback(nil, 2), nil, failureHandler)
end

--[=[
	Similar to [Promise.andThen](#andThen), except the return value is the same as the value passed to the handler. In other words, you can insert a `:tap` into a Promise chain without affecting the value that downstream Promises receive.

	```lua
		getTheValue()
		:tap(print)
		:andThen(function(theValue)
			print("Got", theValue, "even though print returns nil!")
		end)
	```

	If you return a Promise from the tap handler callback, its value will be discarded but `tap` will still wait until it resolves before passing the original value through.

	@param tapHandler (...: any) -> ...any
	@return Promise<...any>
]=]
function Promise.prototype:tap(tapHandler)
  assert(isCallable(tapHandler), string.format(ERROR_NON_FUNCTION, "Promise:tap"))
  return self:_andThen(debug.traceback(nil, 2), function(...)
    local callbackReturn = tapHandler(...)

    if Promise.is(callbackReturn) then
      local length, values = pack(...)
      return callbackReturn:andThen(function()
        return unpack(values, 1, length)
      end)
    end

    return ...
  end)
end

--[=[
	Attaches an `andThen` handler to this Promise that calls the given callback with the predefined arguments. The resolved value is discarded.

	```lua
		promise:andThenCall(someFunction, "some", "arguments")
	```

	This is sugar for

	```lua
		promise:andThen(function()
		return someFunction("some", "arguments")
		end)
	```

	@param callback (...: any) -> any
	@param ...? any -- Additional arguments which will be passed to `callback`
	@return Promise
]=]
function Promise.prototype:andThenCall(callback, ...)
  assert(isCallable(callback), string.format(ERROR_NON_FUNCTION, "Promise:andThenCall"))
  local length, values = pack(...)
  return self:_andThen(debug.traceback(nil, 2), function()
    return callback(unpack(values, 1, length))
  end)
end

--[=[
	Attaches an `andThen` handler to this Promise that discards the resolved value and returns the given value from it.

	```lua
		promise:andThenReturn("some", "values")
	```

	This is sugar for

	```lua
		promise:andThen(function()
			return "some", "values"
		end)
	```

	:::caution
	Promises are eager, so if you pass a Promise to `andThenReturn`, it will begin executing before `andThenReturn` is reached in the chain. Likewise, if you pass a Promise created from [[Promise.reject]] into `andThenReturn`, it's possible that this will trigger the unhandled rejection warning. If you need to return a Promise, it's usually best practice to use [[Promise.andThen]].
	:::

	@param ... any -- Values to return from the function
	@return Promise
]=]
function Promise.prototype:andThenReturn(...)
  local length, values = pack(...)
  return self:_andThen(debug.traceback(nil, 2), function()
    return unpack(values, 1, length)
  end)
end

--[=[
	Cancels this promise, preventing the promise from resolving or rejecting. Does not do anything if the promise is already settled.

	Cancellations will propagate upwards and downwards through chained promises.

	Promises will only be cancelled if all of their consumers are also cancelled. This is to say that if you call `andThen` twice on the same promise, and you cancel only one of the child promises, it will not cancel the parent promise until the other child promise is also cancelled.

	```lua
		promise:cancel()
	```
]=]
function Promise.prototype:cancel()
  if self._status ~= Promise.Status.Started then
    return
  end

  self._status = Promise.Status.Cancelled

  if self._cancellationHook then
    self._cancellationHook()
  end

  coroutine.close(self._thread)

  if self._parent then
    self._parent:_consumerCancelled(self)
  end

  for child in pairs(self._consumers) do
    child:cancel()
  end

  self:_finalize()
end

--[[
	Used to decrease the number of consumers by 1, and if there are no more,
	cancel this promise.
]]
function Promise.prototype:_consumerCancelled(consumer)
  if self._status ~= Promise.Status.Started then
    return
  end

  self._consumers[consumer] = nil

  if next(self._consumers) == nil then
    self:cancel()
  end
end

--[[
	Used to set a handler for when the promise resolves, rejects, or is
	cancelled.
]]
function Promise.prototype:_finally(traceback, finallyHandler)
  self._unhandledRejection = false

  local promise = Promise._new(traceback, function(resolve, reject, onCancel)
    local handlerPromise

    onCancel(function()
      -- The finally Promise is not a proper consumer of self. We don't care about the resolved value.
      -- All we care about is running at the end. Therefore, if self has no other consumers, it's safe to
      -- cancel. We don't need to hold out cancelling just because there's a finally handler.
      self:_consumerCancelled(self)

      if handlerPromise then
        handlerPromise:cancel()
      end
    end)

    local finallyCallback = resolve
    if finallyHandler then
      finallyCallback = function(...)
        local ok, _, resultList = runExecutor(traceback, finallyHandler, ...)
        local result = resultList[1]
        if not ok then
          return reject(result)
        end

        if Promise.is(result) then
          handlerPromise = result

          result
            :finally(function(status)
              if status ~= Promise.Status.Rejected then
                resolve(self)
              end
            end)
            :catch(function(...)
              reject(...)
            end)
        else
          resolve(self)
        end
      end
    end

    if self._status == Promise.Status.Started then
      -- The promise is not settled, so queue this.
      table.insert(self._queuedFinally, finallyCallback)
    else
      -- The promise already settled or was cancelled, run the callback now.
      finallyCallback(self._status)
    end
  end)

  return promise
end

--[=[
	Set a handler that will be called regardless of the promise's fate. The handler is called when the promise is
	resolved, rejected, *or* cancelled.

	Returns a new Promise that:
	- resolves with the same values that this Promise resolves with.
	- rejects with the same values that this Promise rejects with.
	- is cancelled if this Promise is cancelled.

	If the value you return from the handler is a Promise:
	- We wait for the Promise to resolve, but we ultimately discard the resolved value.
	- If the returned Promise rejects, the Promise returned from `finally` will reject with the rejected value from the
	*returned* promise.
	- If the `finally` Promise is cancelled, and you returned a Promise from the handler, we cancel that Promise too.

	Otherwise, the return value from the `finally` handler is entirely discarded.

	:::note Cancellation
	As of Promise v4, `Promise:finally` does not count as a consumer of the parent Promise for cancellation purposes.
	This means that if all of a Promise's consumers are cancelled and the only remaining callbacks are finally handlers,
	the Promise is cancelled and the finally callbacks run then and there.

	Cancellation still propagates through the `finally` Promise though: if you cancel the `finally` Promise, it can cancel
	its parent Promise if it had no other consumers. Likewise, if the parent Promise is cancelled, the `finally` Promise
	will also be cancelled.
	:::

	```lua
	local thing = createSomething()

	doSomethingWith(thing)
		:andThen(function()
			print("It worked!")
			-- do something..
		end)
		:catch(function()
			warn("Oh no it failed!")
		end)
		:finally(function()
			-- either way, destroy thing

			thing:Destroy()
		end)

	```

	@param finallyHandler (status: Status) -> ...any
	@return Promise<...any>
]=]
function Promise.prototype:finally(finallyHandler)
  assert(finallyHandler == nil or isCallable(finallyHandler), string.format(ERROR_NON_FUNCTION, "Promise:finally"))
  return self:_finally(debug.traceback(nil, 2), finallyHandler)
end

--[=[
	Same as `andThenCall`, except for `finally`.

	Attaches a `finally` handler to this Promise that calls the given callback with the predefined arguments.

	@param callback (...: any) -> any
	@param ...? any -- Additional arguments which will be passed to `callback`
	@return Promise
]=]
function Promise.prototype:finallyCall(callback, ...)
  assert(isCallable(callback), string.format(ERROR_NON_FUNCTION, "Promise:finallyCall"))
  local length, values = pack(...)
  return self:_finally(debug.traceback(nil, 2), function()
    return callback(unpack(values, 1, length))
  end)
end

--[=[
	Attaches a `finally` handler to this Promise that discards the resolved value and returns the given value from it.

	```lua
		promise:finallyReturn("some", "values")
	```

	This is sugar for

	```lua
		promise:finally(function()
			return "some", "values"
		end)
	```

	@param ... any -- Values to return from the function
	@return Promise
]=]
function Promise.prototype:finallyReturn(...)
  local length, values = pack(...)
  return self:_finally(debug.traceback(nil, 2), function()
    return unpack(values, 1, length)
  end)
end

--[=[
	Yields the current thread until the given Promise completes. Returns the Promise's status, followed by the values that the promise resolved or rejected with.

	@yields
	@return Status -- The Status representing the fate of the Promise
	@return ...any -- The values the Promise resolved or rejected with.
]=]
function Promise.prototype:awaitStatus()
  self._unhandledRejection = false

  if self._status == Promise.Status.Started then
    local thread = coroutine.running()

    self
      :finally(function()
        task.spawn(thread)
      end)
      -- The finally promise can propagate rejections, so we attach a catch handler to prevent the unhandled
      -- rejection warning from appearing
      :catch(
        function() end
      )

    coroutine.yield()
  end

  if self._status == Promise.Status.Resolved then
    return self._status, unpack(self._values, 1, self._valuesLength)
  elseif self._status == Promise.Status.Rejected then
    return self._status, unpack(self._values, 1, self._valuesLength)
  end

  return self._status
end

local function awaitHelper(status, ...)
  return status == Promise.Status.Resolved, ...
end

--[=[
	Yields the current thread until the given Promise completes. Returns true if the Promise resolved, followed by the values that the promise resolved or rejected with.

	:::caution
	If the Promise gets cancelled, this function will return `false`, which is indistinguishable from a rejection. If you need to differentiate, you should use [[Promise.awaitStatus]] instead.
	:::

	```lua
		local worked, value = getTheValue():await()

	if worked then
		print("got", value)
	else
		warn("it failed")
	end
	```

	@yields
	@return boolean -- `true` if the Promise successfully resolved
	@return ...any -- The values the Promise resolved or rejected with.
]=]
function Promise.prototype:await()
  return awaitHelper(self:awaitStatus())
end

local function expectHelper(status, ...)
  if status ~= Promise.Status.Resolved then
    error((...) == nil and "Expected Promise rejected with no value." or (...), 3)
  end

  return ...
end

--[=[
	Yields the current thread until the given Promise completes. Returns the values that the promise resolved with.

	```lua
	local worked = pcall(function()
		print("got", getTheValue():expect())
	end)

	if not worked then
		warn("it failed")
	end
	```

	This is essentially sugar for:

	```lua
	select(2, assert(promise:await()))
	```

	**Errors** if the Promise rejects or gets cancelled.

	@error any -- Errors with the rejection value if this Promise rejects or gets cancelled.
	@yields
	@return ...any -- The values the Promise resolved with.
]=]
function Promise.prototype:expect()
  return expectHelper(self:awaitStatus())
end

-- Backwards compatibility
Promise.prototype.awaitValue = Promise.prototype.expect

--[[
	Intended for use in tests.

	Similar to await(), but instead of yielding if the promise is unresolved,
	_unwrap will throw. This indicates an assumption that a promise has
	resolved.
]]
function Promise.prototype:_unwrap()
  if self._status == Promise.Status.Started then
    error("Promise has not resolved or rejected.", 2)
  end

  local success = self._status == Promise.Status.Resolved

  return success, unpack(self._values, 1, self._valuesLength)
end

function Promise.prototype:_resolve(...)
  if self._status ~= Promise.Status.Started then
    if Promise.is((...)) then
      (...):_consumerCancelled(self)
    end
    return
  end

  -- If the resolved value was a Promise, we chain onto it!
  if Promise.is((...)) then
    -- Without this warning, arguments sometimes mysteriously disappear
    if select("#", ...) > 1 then
      local message = string.format(
        "When returning a Promise from andThen, extra arguments are " .. "discarded! See:\n\n%s",
        self._source
      )
      warn(message)
    end

    local chainedPromise = ...

    local promise = chainedPromise:andThen(function(...)
      self:_resolve(...)
    end, function(...)
      local maybeRuntimeError = chainedPromise._values[1]

      -- Backwards compatibility < v2
      if chainedPromise._error then
        maybeRuntimeError = Error.new({
          error = chainedPromise._error,
          kind = Error.Kind.ExecutionError,
          context = "[No stack trace available as this Promise originated from an older version of the Promise library (< v2)]",
        })
      end

      if Error.isKind(maybeRuntimeError, Error.Kind.ExecutionError) then
        return self:_reject(maybeRuntimeError:extend({
          error = "This Promise was chained to a Promise that errored.",
          trace = "",
          context = string.format(
            "The Promise at:\n\n%s\n...Rejected because it was chained to the following Promise, which encountered an error:\n",
            self._source
          ),
        }))
      end

      self:_reject(...)
    end)

    if promise._status == Promise.Status.Cancelled then
      self:cancel()
    elseif promise._status == Promise.Status.Started then
      -- Adopt ourselves into promise for cancellation propagation.
      self._parent = promise
      promise._consumers[self] = true
    end

    return
  end

  self._status = Promise.Status.Resolved
  self._valuesLength, self._values = pack(...)

  -- We assume that these callbacks will not throw errors.
  for _, callback in ipairs(self._queuedResolve) do
    coroutine.wrap(callback)(...)
  end

  self:_finalize()
end

function Promise.prototype:_reject(...)
  if self._status ~= Promise.Status.Started then
    return
  end

  self._status = Promise.Status.Rejected
  self._valuesLength, self._values = pack(...)

  -- If there are any rejection handlers, call those!
  if not isEmpty(self._queuedReject) then
    -- We assume that these callbacks will not throw errors.
    for _, callback in ipairs(self._queuedReject) do
      coroutine.wrap(callback)(...)
    end
  else
    -- At this point, no one was able to observe the error.
    -- An error handler might still be attached if the error occurred
    -- synchronously. We'll wait one tick, and if there are still no
    -- observers, then we should put a message in the console.

    local err = tostring((...))

    coroutine.wrap(function()
      Promise._timeEvent:Wait()

      -- Someone observed the error, hooray!
      if not self._unhandledRejection then
        return
      end

      -- Build a reasonable message
      local message = string.format("Unhandled Promise rejection:\n\n%s\n\n%s", err, self._source)

      for _, callback in ipairs(Promise._unhandledRejectionCallbacks) do
        task.spawn(callback, self, unpack(self._values, 1, self._valuesLength))
      end

      if Promise.TEST then
        -- Don't spam output when we're running tests.
        return
      end

      warn(message)
    end)()
  end

  self:_finalize()
end

--[[
	Calls any :finally handlers. We need this to be a separate method and
	queue because we must call all of the finally callbacks upon a success,
	failure, *and* cancellation.
]]
function Promise.prototype:_finalize()
  for _, callback in ipairs(self._queuedFinally) do
    -- Purposefully not passing values to callbacks here, as it could be the
    -- resolved values, or rejected errors. If the developer needs the values,
    -- they should use :andThen or :catch explicitly.
    coroutine.wrap(callback)(self._status)
  end

  self._queuedFinally = nil
  self._queuedReject = nil
  self._queuedResolve = nil

  -- Clear references to other Promises to allow gc
  if not Promise.TEST then
    self._parent = nil
    self._consumers = nil
  end

  task.defer(coroutine.close, self._thread)
end

--[=[
	Chains a Promise from this one that is resolved if this Promise is already resolved, and rejected if it is not resolved at the time of calling `:now()`. This can be used to ensure your `andThen` handler occurs on the same frame as the root Promise execution.

	```lua
	doSomething()
		:now()
		:andThen(function(value)
			print("Got", value, "synchronously.")
		end)
	```

	If this Promise is still running, Rejected, or Cancelled, the Promise returned from `:now()` will reject with the `rejectionValue` if passed, otherwise with a `Promise.Error(Promise.Error.Kind.NotResolvedInTime)`. This can be checked with [[Error.isKind]].

	@param rejectionValue? any -- The value to reject with if the Promise isn't resolved
	@return Promise
]=]
function Promise.prototype:now(rejectionValue)
  local traceback = debug.traceback(nil, 2)
  if self._status == Promise.Status.Resolved then
    return self:_andThen(traceback, function(...)
      return ...
    end)
  else
    return Promise.reject(rejectionValue == nil and Error.new({
      kind = Error.Kind.NotResolvedInTime,
      error = "This Promise was not resolved in time for :now()",
      context = ":now() was called at:\n\n" .. traceback,
    }) or rejectionValue)
  end
end

--[=[
	Repeatedly calls a Promise-returning function up to `times` number of times, until the returned Promise resolves.

	If the amount of retries is exceeded, the function will return the latest rejected Promise.

	```lua
	local function canFail(a, b, c)
		return Promise.new(function(resolve, reject)
			-- do something that can fail

			local failed, thing = doSomethingThatCanFail(a, b, c)

			if failed then
				reject("it failed")
			else
				resolve(thing)
			end
		end)
	end

	local MAX_RETRIES = 10
	local value = Promise.retry(canFail, MAX_RETRIES, "foo", "bar", "baz") -- args to send to canFail
	```

	@since 3.0.0
	@param callback (...: P) -> Promise<T>
	@param times number
	@param ...? P
	@return Promise<T>
]=]
function Promise.retry(callback, times, ...)
  assert(isCallable(callback), "Parameter #1 to Promise.retry must be a function")
  assert(type(times) == "number", "Parameter #2 to Promise.retry must be a number")

  local args, length = { ... }, select("#", ...)

  return Promise.resolve(callback(...)):catch(function(...)
    if times > 0 then
      return Promise.retry(callback, times - 1, unpack(args, 1, length))
    else
      return Promise.reject(...)
    end
  end)
end

--[=[
	Repeatedly calls a Promise-returning function up to `times` number of times, waiting `seconds` seconds between each
	retry, until the returned Promise resolves.

	If the amount of retries is exceeded, the function will return the latest rejected Promise.

	@since v3.2.0
	@param callback (...: P) -> Promise<T>
	@param times number
	@param seconds number
	@param ...? P
	@return Promise<T>
]=]
function Promise.retryWithDelay(callback, times, seconds, ...)
  assert(isCallable(callback), "Parameter #1 to Promise.retry must be a function")
  assert(type(times) == "number", "Parameter #2 (times) to Promise.retry must be a number")
  assert(type(seconds) == "number", "Parameter #3 (seconds) to Promise.retry must be a number")

  local args, length = { ... }, select("#", ...)

  return Promise.resolve(callback(...)):catch(function(...)
    if times > 0 then
      Promise.delay(seconds):await()

      return Promise.retryWithDelay(callback, times - 1, seconds, unpack(args, 1, length))
    else
      return Promise.reject(...)
    end
  end)
end

--[=[
	Converts an event into a Promise which resolves the next time the event fires.

	The optional `predicate` callback, if passed, will receive the event arguments and should return `true` or `false`, based on if this fired event should resolve the Promise or not. If `true`, the Promise resolves. If `false`, nothing happens and the predicate will be rerun the next time the event fires.

	The Promise will resolve with the event arguments.

	:::tip
	This function will work given any object with a `Connect` method. This includes all Roblox events.
	:::

	```lua
	-- Creates a Promise which only resolves when `somePart` is touched
	-- by a part named `"Something specific"`.
	return Promise.fromEvent(somePart.Touched, function(part)
		return part.Name == "Something specific"
	end)
	```

	@since 3.0.0
	@param event Event -- Any object with a `Connect` method. This includes all Roblox events.
	@param predicate? (...: P) -> boolean -- A function which determines if the Promise should resolve with the given value, or wait for the next event to check again.
	@return Promise<P>
]=]
function Promise.fromEvent(event, predicate)
  predicate = predicate or function()
    return true
  end

  return Promise._new(debug.traceback(nil, 2), function(resolve, _, onCancel)
    local connection
    local shouldDisconnect = false

    local function disconnect()
      connection:Disconnect()
      connection = nil
    end

    -- We use shouldDisconnect because if the callback given to Connect is called before
    -- Connect returns, connection will still be nil. This happens with events that queue up
    -- events when there's nothing connected, such as RemoteEvents

    connection = event:Connect(function(...)
      local callbackValue = predicate(...)

      if callbackValue == true then
        resolve(...)

        if connection then
          disconnect()
        else
          shouldDisconnect = true
        end
      elseif type(callbackValue) ~= "boolean" then
        error("Promise.fromEvent predicate should always return a boolean")
      end
    end)

    if shouldDisconnect and connection then
      return disconnect()
    end

    onCancel(disconnect)
  end)
end

--[=[
	Registers a callback that runs when an unhandled rejection happens. An unhandled rejection happens when a Promise
	is rejected, and the rejection is not observed with `:catch`.

	The callback is called with the actual promise that rejected, followed by the rejection values.

	@since v3.2.0
	@param callback (promise: Promise, ...: any) -- A callback that runs when an unhandled rejection happens.
	@return () -> () -- Function that unregisters the `callback` when called
]=]
function Promise.onUnhandledRejection(callback)
  table.insert(Promise._unhandledRejectionCallbacks, callback)

  return function()
    local index = table.find(Promise._unhandledRejectionCallbacks, callback)

    if index then
      table.remove(Promise._unhandledRejectionCallbacks, index)
    end
  end
end

return Promise
````

## s0409-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/pkg/Shake.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `249682dc8b76a5a026c1d842853e829d864ac226e95fa957fcee25613ae662bb`.

````lua
--[[
MIT License

Copyright © 2025 Stephen Leitnick

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

--!native
-- source: https://github.com/Sleitnick/RbxUtil
local RunService = game:GetService("RunService")

--[=[
	@within Shake
	@type UpdateCallbackFn () -> (position: Vector3, rotation: Vector3, completed: boolean)
]=]
type UpdateCallbackFn = () -> (Vector3, Vector3, boolean)

export type Shake = {
  Amplitude: number,
  Frequency: number,
  FadeInTime: number,
  FadeOutTime: number,
  SustainTime: number,
  Sustain: boolean,
  PositionInfluence: Vector3,
  RotationInfluence: Vector3,
  TimeFunction: () -> number,

  Start: (self: Shake) -> (),
  Stop: (self: Shake) -> (),
  IsShaking: (self: Shake) -> boolean,
  StopSustain: (self: Shake) -> (),
  Update: (self: Shake) -> (Vector3, Vector3, boolean),
  OnSignal: (
    self: Shake,
    signal: RBXScriptSignal,
    callback: (Vector3, Vector3, boolean) -> ()
  ) -> RBXScriptConnection,
  BindToRenderStep: (self: Shake, name: string, priority: number, callback: (Vector3, Vector3, boolean) -> ()) -> (),
  Clone: (self: Shake) -> Shake,
  Destroy: (self: Shake) -> (),
}

local rng = Random.new()
local renderId = 0

--[=[
	@class Shake
	Create realistic shake effects, such as camera or object shakes.

	Creating a shake is very simple with this module. For every shake,
	simply create a shake instance by calling `Shake.new()`. From
	there, configure the shake however desired. Once configured,
	call `shake:Start()` and then bind a function to it with either
	`shake:OnSignal(...)` or `shake:BindToRenderStep(...)`.
	
	The shake will output its values to the connected function, and then
	automatically stop and clean up its connections once completed.

	Shake instances can be reused indefinitely. However, only one shake
	operation per instance can be running. If more than one is needed
	of the same configuration, simply call `shake:Clone()` to duplicate
	it.

	Example of a simple camera shake:
	```lua
	local priority = Enum.RenderPriority.Last.Value

	local shake = Shake.new()
	shake.FadeInTime = 0
	shake.Frequency = 0.1
	shake.Amplitude = 5
	shake.RotationInfluence = Vector3.new(0.1, 0.1, 0.1)

	shake:Start()
	shake:BindToRenderStep(Shake.NextRenderName(), priority, function(pos, rot, isDone)
		camera.CFrame *= CFrame.new(pos) * CFrame.Angles(rot.X, rot.Y, rot.Z)
	end)
	```

	Shakes will automatically stop once the shake has been completed. Shakes can
	also be used continuously if the `Sustain` property is set to `true`.

	## Fixing drift

	If you are not controlling the initial CFrame of the camera (i.e. using Roblox's camera scripts),
	then you might run into odd behavior with the above example. This is because Roblox's camera
	scripts are influenced by the current CFrame value of the camera. Thus, the shake effect causes
	odd side-effects, especially noticeable at higher FPS.

	The solution is to simply store the camera's CFrame before applying the shake CFrame, and then
	reapplying this stored CFrame value after rendering is complete (e.g. on Heartbeat).

	```lua
	local camCf: CFrame

	shake:BindToRenderStep(Shake.NextRenderName(), priority, function(pos, rot, isDone)
		-- Store the CFrame value that was set from Roblox's camera scripts:
		camCf = camera.CFrame

		camera.CFrame *= CFrame.new(pos) * CFrame.Angles(rot.X, rot.Y, rot.Z)
	end)

	RunService.Heartbeat:Connect(function()
		-- Reapply the camera script CFrame before they run again.
		-- Heartbeat runs AFTER Roblox has rendered, so it will not affect the camera this frame.
		camera.CFrame = camCf
	end)
	```

	## Configuration

	Here are some more helpful configuration examples:

	```lua
	local shake = Shake.new()

	-- The magnitude of the shake. Larger numbers means larger shakes.
	shake.Amplitude = 5

	-- The speed of the shake. Smaller frequencies mean faster shakes.
	shake.Frequency = 0.1

	 -- Fade-in time before max amplitude shake. Set to 0 for immediate shake.
	shake.FadeInTime = 0

	-- Fade-out time. Set to 0 for immediate cutoff.
	shake.FadeOutTime = 0

	-- How long the shake sustains full amplitude before fading out
	shake.SustainTime = 1

	-- Set to true to never end the shake. Call shake:StopSustain() to start the fade-out.
	shake.Sustain = true

	-- Multiplies against the shake vector to control the final amplitude of the position.
	-- Can be seen internally as: position = shakeVector * fadeInOut * positionInfluence
	shake.PositionInfluence = Vector3.one

	-- Multiplies against the shake vector to control the final amplitude of the rotation.
	-- Can be seen internally as: position = shakeVector * fadeInOut * rotationInfluence
	shake.RotationInfluence = Vector3.new(0.1, 0.1, 0.1)

	```
]=]
local Shake = {}
Shake.__index = Shake

--[=[
	@within Shake
	@prop Amplitude number
	Amplitude of the overall shake. For instance, an amplitude of `3` would mean the
	peak magnitude for the outputted shake vectors would be about `3`.

	Defaults to `1`.
]=]

--[=[
	@within Shake
	@prop Frequency number
	Frequency of the overall shake. This changes how slow or fast the
	shake occurs.

	Defaults to `1`.
]=]

--[=[
	@within Shake
	@prop FadeInTime number
	How long it takes for the shake to fade in, measured in seconds.

	Defaults to `1`.
]=]

--[=[
	@within Shake
	@prop FadeOutTime number
	How long it takes for the shake to fade out, measured in seconds.

	Defaults to `1`.
]=]

--[=[
	@within Shake
	@prop SustainTime number
	How long it takes for the shake sustains itself after fading in and
	before fading out.
	
	To sustain a shake indefinitely, set `Sustain`
	to `true`, and call the `StopSustain()` method to stop the sustain
	and fade out the shake effect.

	Defaults to `0`.
]=]

--[=[
	@within Shake
	@prop Sustain boolean
	If `true`, the shake will sustain itself indefinitely once it fades
	in. If `StopSustain()` is called, the sustain will end and the shake
	will fade out based on the `FadeOutTime`.

	Defaults to `false`.
]=]

--[=[
	@within Shake
	@prop PositionInfluence Vector3
	This is similar to `Amplitude` but multiplies against each axis
	of the resultant shake vector, and only affects the position vector.

	Defaults to `Vector3.one`.
]=]

--[=[
	@within Shake
	@prop RotationInfluence Vector3
	This is similar to `Amplitude` but multiplies against each axis
	of the resultant shake vector, and only affects the rotation vector.

	Defaults to `Vector3.one`.
]=]

--[=[
	@within Shake
	@prop TimeFunction () -> number
	The function used to get the current time. This defaults to
	`time` during runtime, and `os.clock` otherwise. Usually this
	will not need to be set, but it can be optionally configured
	if desired.
]=]

--[=[
	@return Shake
	Construct a new Shake instance.
]=]
function Shake.new(): Shake
  local self = setmetatable({}, Shake)

  self.Amplitude = 1
  self.Frequency = 1
  self.FadeInTime = 1
  self.FadeOutTime = 1
  self.SustainTime = 0
  self.Sustain = false
  self.PositionInfluence = Vector3.one
  self.RotationInfluence = Vector3.one
  self.TimeFunction = if RunService:IsRunning() then time else os.clock

  self._timeOffset = rng:NextNumber(-1e6, 1e6)
  self._startTime = 0
  self._running = false
  self._signalConnections = {}
  self._renderBindings = {}

  return self
end

--[=[
	Apply an inverse square intensity multiplier to the given vector based on the
	distance away from some source. This can be used to simulate shake intensity
	based on the distance the shake is occurring from some source.

	For instance, if the shake is caused by an explosion in the game, the shake
	can be calculated as such:

	```lua
	local function Explosion(positionOfExplosion: Vector3)

		local cam = workspace.CurrentCamera
		local renderPriority = Enum.RenderPriority.Last.Value

		local shake = Shake.new()
		-- Set shake properties here

		local function ExplosionShake(pos: Vector3, rot: Vector3)
			local distance = (cam.CFrame.Position - positionOfExplosion).Magnitude
			pos = Shake.InverseSquare(pos, distance)
			rot = Shake.InverseSquare(rot, distance)
			cam.CFrame *= CFrame.new(pos) * CFrame.Angles(rot.X, rot.Y, rot.Z)
		end

		shake:BindToRenderStep("ExplosionShake", renderPriority, ExplosionShake)

	end
	```
]=]
function Shake.InverseSquare(shake: Vector3, distance: number): Vector3
  if distance < 1 then
    distance = 1
  end
  local intensity = 1 / (distance * distance)
  return shake * intensity
end

--[=[
	Returns a unique render name for every call, which can
	be used with the `BindToRenderStep` method optionally.

	```lua
	shake:BindToRenderStep(Shake.NextRenderName(), ...)
	```
]=]
function Shake.NextRenderName(): string
  renderId += 1
  return ("__shake_%.4i__"):format(renderId)
end

--[=[
	Start the shake effect.

	:::note
	This **must** be called before calling `Update`. As such, it should also be
	called once before or after calling `OnSignal` or `BindToRenderStep` methods.
	:::
]=]
function Shake:Start()
  self._startTime = self.TimeFunction()
  self._running = true
end

--[=[
	Stops the shake effect. If using `OnSignal` or `BindToRenderStep`, those bound
	functions will be disconnected/unbound.

	`Stop` is automatically called when the shake effect is completed _or_ when the
	`Destroy` method is called.
]=]
function Shake:Stop()
  self._running = false

  for _, name in self._renderBindings do
    RunService:UnbindFromRenderStep(name)
  end
  table.clear(self._renderBindings)

  for _, conn in self._signalConnections do
    conn:Disconnect()
  end
  table.clear(self._signalConnections)
end

--[=[
	Returns `true` if the shake instance is currently running,
	otherwise returns `false`.
]=]
function Shake:IsShaking(): boolean
  return self._running
end

--[=[
	Schedules a sustained shake to stop. This works by setting the
	`Sustain` field to `false` and letting the shake effect fade out
	based on the `FadeOutTime` field.
]=]
function Shake:StopSustain()
  local now = self.TimeFunction()
  self.Sustain = false
  self.SustainTime = (now - self._startTime) - self.FadeInTime
end

--[=[
	Calculates the current shake vector. This should be continuously
	called inside a loop, such as `RunService.Heartbeat`. Alternatively,
	`OnSignal` or `BindToRenderStep` can be used to automatically call
	this function.

	Returns a tuple of three values:
	1. `position: Vector3` - Position shake offset
	2. `rotation: Vector3` - Rotation shake offset
	3. `completed: boolean` - Flag indicating if the shake is finished

	```lua
	local hb
	hb = RunService.Heartbeat:Connect(function()
		local offsetPosition, offsetRotation, isDone = shake:Update()
		if isDone then
			hb:Disconnect()
		end
		-- Use `offsetPosition` and `offsetRotation` here
	end)
	```
]=]
function Shake:Update(): (Vector3, Vector3, boolean)
  local done = false

  local now = self.TimeFunction()
  local dur = now - self._startTime

  local noiseInput = ((now + self._timeOffset) / self.Frequency) % 10000

  local multiplierFadeIn = 1
  local multiplierFadeOut = 1
  if dur < self.FadeInTime then
    -- Fade in
    multiplierFadeIn = dur / self.FadeInTime
  end
  if not self.Sustain and dur > self.FadeInTime + self.SustainTime then
    if self.FadeOutTime == 0 then
      done = true
    else
      -- Fade out
      multiplierFadeOut = 1 - (dur - self.FadeInTime - self.SustainTime) / self.FadeOutTime
      if not self.Sustain and dur >= self.FadeInTime + self.SustainTime + self.FadeOutTime then
        done = true
      end
    end
  end

  local offset = Vector3.new(
    math.noise(noiseInput, 0) / 2,
    math.noise(0, noiseInput) / 2,
    math.noise(noiseInput, noiseInput) / 2
  ) * self.Amplitude * math.min(multiplierFadeIn, multiplierFadeOut)

  if done then
    self:Stop()
  end

  return self.PositionInfluence * offset, self.RotationInfluence * offset, done
end

--[=[
	@param signal Signal | RBXScriptSignal
	@param callbackFn UpdateCallbackFn
	@return Connection | RBXScriptConnection

	Bind the `Update` method to a signal. For instance, this can be used
	to connect to `RunService.Heartbeat`.

	All connections are cleaned up when the shake instance is stopped
	or destroyed.

	```lua
	local function SomeShake(pos: Vector3, rot: Vector3, completed: boolean)
		-- Shake
	end

	shake:OnSignal(RunService.Heartbeat, SomeShake)
	```
]=]
function Shake:OnSignal(signal, callbackFn: UpdateCallbackFn)
  local conn = signal:Connect(function()
    callbackFn(self:Update())
  end)

  table.insert(self._signalConnections, conn)

  return conn
end

--[=[
	@param name string -- Name passed to `RunService:BindToRenderStep`
	@param priority number -- Priority passed to `RunService:BindToRenderStep`
	@param callbackFn UpdateCallbackFn

	Bind the `Update` method to RenderStep.

	All bound functions are cleaned up when the shake instance is stopped
	or destroyed.

	```lua
	local renderPriority = Enum.RenderPriority.Camera.Value

	local function SomeShake(pos: Vector3, rot: Vector3, completed: boolean)
		-- Shake
	end

	shake:BindToRenderStep("SomeShake", renderPriority, SomeShake)
	```
]=]
function Shake:BindToRenderStep(name: string, priority: number, callbackFn: UpdateCallbackFn)
  RunService:BindToRenderStep(name, priority, function()
    callbackFn(self:Update())
  end)

  table.insert(self._renderBindings, name)
end

--[=[
	@return Shake
	Creates a new shake with identical properties as
	this one. This does _not_ clone over playing state,
	and thus the cloned instance will be in a stopped
	state.

	A use-case for using `Clone` would be to create a module
	with a list of shake presets. These presets can be cloned
	when desired for use. For instance, there might be presets
	for explosions, recoil, or earthquakes.

	```lua
	--------------------------------------
	-- Example preset module
	local ShakePresets = {}

	local explosion = Shake.new()
	-- Configure `explosion` shake here
	ShakePresets.Explosion = explosion

	return ShakePresets
	--------------------------------------

	-- Use the module:
	local ShakePresets = require(somewhere.ShakePresets)
	local explosionShake = ShakePresets.Explosion:Clone()
	```
]=]
function Shake:Clone()
  local shake = Shake.new()
  local cloneFields = {
    "Amplitude",
    "Frequency",
    "FadeInTime",
    "FadeOutTime",
    "SustainTime",
    "Sustain",
    "PositionInfluence",
    "RotationInfluence",
    "TimeFunction",
  }
  for _, field in cloneFields do
    shake[field] = self[field]
  end
  return shake
end

--[=[
	Alias for `Stop()`.
]=]
function Shake:Destroy()
  self:Stop()
end

return {
  new = Shake.new,
  InverseSquare = Shake.InverseSquare,
  NextRenderName = Shake.NextRenderName,
}
````

## s0410-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/services/caches.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5cf7f74bb9155dbe82e8b6e51807cfacea3031d3c46284cdf3125ea5e0017231`.

````lua
local ObjectCache = require("../obj/ObjectCache")

local utility = require("../mod/utility")

local caches = {}

function caches.init(scope: { any })
  local shared_part_cache

  do
    local template = Instance.new("Part")
    template.Transparency = 1
    template.Anchored = true
    template.CanCollide = false
    template.CanQuery = false
    template.Locked = true

    local parent = Instance.new("Folder")
    parent.Name = "DO_NOT_REMOVE_ForgeSharedPartCache"
    parent.Archivable = false
    parent.Parent = workspace.Terrain

    utility.protectParent(scope, parent)

    shared_part_cache = ObjectCache.new(template, parent, {
      size = 150,
      on_free = function(item)
        local part = item.value

        part.Transparency = 1

        part.Anchored = true
        part.CanQuery = false
        part.CanCollide = false

        part.CollisionGroup = "ForgeMouseIgnore"

        part.AssemblyLinearVelocity = Vector3.zero
        part.AssemblyAngularVelocity = Vector3.zero

        part.Parent = parent

        -- this is probably not very good for performance lol
        -- but I don't think there's currently a more reasonable
        -- way of recycling parts
        part:ClearAllChildren()
      end,
    })
  end

  local result = {
    shared_part = shared_part_cache,
  }

  table.insert(scope, function()
    shared_part_cache:destroy()
  end)

  return result
end

return caches
````

## s0411-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/services/effects.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `41340665c4db4486487c92765205c3084f6191411127c3d40e777c4595cf987a`.

````lua
local types = require("../types")
local logger = require("../mod/logger")
local utility = require("../mod/utility")
local emitters = require("../emitters")

local Promise = require("../pkg/Promise")

local EffectSelectors = table.concat({
  "Beam",
  "Trail",
  "Sound",
  "ParticleEmitter",

  -- Beziers
  `.{utility.BEZIER_TAG}`,

  -- Lightning bolts
  `.{utility.LIGHTNING_TAG}`,

  -- Spin models
  "Model",

  -- Camera shakes
  "RayValue",

  -- Screen effects
  "BasePart[$Enabled=true]",

  -- Shockwave effects
  "#Rings > Part",
  "#Lines > Part",
  "#Debris > Part",
}, ",")

local effects = {}

local api_ref: types.Api?

function effects.init(api: types.Api)
  api_ref = api
end

function effects.deinit()
  api_ref = nil
end

function effects.emit(depth: number, ...: Instance): types.EmitEnv
  if not api_ref or not api_ref.setup then
    logger.error("effects service not initialized")
    return { Finished = Promise.resolve() }
  end

  local sharedUncMap: { [Instance]: number } = {}
  local sharedRefMap: { [Instance]: Instance } = {}

  local legacyScale = 1

  local list = { ... }
  local rootPromises = {}

  local function queryAndEmitDescendants(obj: Instance, baseDepth: number): { any }
    local allDesc = obj:QueryDescendants(EffectSelectors)
    local totalDesc = #allDesc

    if totalDesc == 0 then
      return {}
    end

    local promises = table.create(totalDesc)

    local skipCache: { [Instance]: boolean } = {}
    local depthCache: { [Instance]: number } = {}

    skipCache[obj] = false
    depthCache[obj] = baseDepth

    for _, desc in allDesc do
      local ancestors = {}
      local current = desc.Parent

      while depthCache[current] == nil do
        table.insert(ancestors, current)
        current = current.Parent
      end

      local shouldSkip = skipCache[current]
      local currentDepth = depthCache[current]

      for i = #ancestors, 1, -1 do
        local ancestor = ancestors[i]

        currentDepth += 1
        depthCache[ancestor] = currentDepth

        if not shouldSkip then
          shouldSkip = utility.shouldSkipNested(ancestor) or ancestor:HasTag(utility.EMIT_EXCLUDE_TAG)
        end

        skipCache[ancestor] = shouldSkip
      end

      if not shouldSkip then
        table.insert(
          promises,
          utility.createEmitPromise(effects, desc, depthCache[desc.Parent], function(scope)
            emitters.dispatch(desc, scope, sharedUncMap, sharedRefMap, api_ref.caches.shared_part, legacyScale)
          end)
        )
      end
    end

    return promises
  end

  for _, obj in list do
    -- screen effects
    if
      obj:IsA("BasePart")
      and obj:GetAttribute("Enabled")
      and not utility.findFirstClassWithTag(obj, "Attachment", utility.SHOCKWAVE_TAG)
    then
      if utility.lock(obj) then
        continue
      end

      local anc = obj:FindFirstAncestorOfClass("Model")

      if anc and not utility.isSpinModelStatic(anc) then
        continue
      end

      local lockThread = coroutine.running()

      local scope = {}
      scope.depth = depth
      scope.effects = effects

      local await = emitters.screen(obj, scope)

      if await then
        local innerPromises = queryAndEmitDescendants(obj, depth + 1)

        if #innerPromises > 0 then
          table.insert(
            rootPromises,
            Promise.all(innerPromises):finally(function()
              utility.unlock(obj, lockThread)
              utility.cleanupScope(scope)
            end)
          )
        else
          utility.unlock(obj, lockThread)
          utility.cleanupScope(scope)
        end
      end
    -- other effects
    else
      table.insert(
        rootPromises,
        utility.createEmitPromise(effects, obj, depth, function(scope)
          emitters.dispatch(obj, scope, sharedUncMap, sharedRefMap, api_ref.caches.shared_part, legacyScale)
        end)
      )

      if not utility.shouldSkipNested(obj) then
        local descendantPromises = queryAndEmitDescendants(obj, depth + 1)

        for _, promise in descendantPromises do
          table.insert(rootPromises, promise)
        end
      end
    end
  end

  local env = {
    Finished = Promise.all(rootPromises),
  }

  return env
end

function effects.prepareEmitFolder(obj: Instance, folderName: string, scope: types.scope): Folder?
  local folder = obj:FindFirstChild(folderName)

  if folder and folder:IsA("Folder") then
    folder.Parent = nil
    table.insert(scope, folder)
    return folder
  end

  return nil
end

function effects.prepareEmitOnFinish(obj: Instance, scope: types.scope): Folder?
  return effects.prepareEmitFolder(obj, "EmitOnFinish", scope)
end

function effects.emitNested(part: Instance, depth: number): types.EmitEnv
  if not api_ref or not api_ref.setup then
    return { Finished = Promise.resolve() }
  end

  local children = part:GetChildren()

  if #children == 0 then
    return { Finished = Promise.resolve() }
  end

  return effects.emit(depth, table.unpack(children))
end

function effects.emitFromFolder(folder: Folder?, targetParent: Instance, depth: number): types.EmitEnv
  if not folder then
    return { Finished = Promise.resolve() }
  end

  local children = folder:GetChildren()

  if #children == 0 then
    return { Finished = Promise.resolve() }
  end

  for _, child in children do
    child.Parent = targetParent
  end

  return effects.emit(depth, table.unpack(children))
end

function effects.emitOnFinish(emitOnFinish: Folder?, targetParent: Instance, depth: number): types.EmitEnv
  return effects.emitFromFolder(emitOnFinish, targetParent, depth)
end

return effects
````

## s0412-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/services/enabled_effects.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `95f6b46ac897318e34152dd79046154738ab73a082ed84713ce3218b84a60100`.

````lua
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local attr = require("../mod/attributes")
local types = require("../types")
local utility = require("../mod/utility")
local emitters = require("../emitters")

local enabled_effects = {}

function enabled_effects.init(scope: types.scope, shared_part_cache: any, effects_service: any)
  local enabledScopes = {}

  local function removeEnabledEffect(obj: Instance)
    local effectScope = enabledScopes[obj]

    if effectScope then
      utility.cleanupScope(effectScope)
    end

    enabledScopes[obj] = nil
  end

  local function addEnabledEffect(obj: Instance)
    -- Find which effect type this object is
    local effectConfig = nil

    for _, config in emitters.enabled_registry do
      if config.check(obj) then
        effectConfig = config
        break
      end
    end

    if not effectConfig then
      return
    end

    local tempScope = {} :: { any }
    local preEffectScope = {} :: { any }

    table.insert(preEffectScope, tempScope)

    enabledScopes[obj] = preEffectScope

    table.insert(
      preEffectScope,
      obj.AncestryChanged:Connect(function()
        if obj:IsDescendantOf(workspace) or (obj.Parent and obj.Parent:HasTag("AllowEmitting")) then
          if not enabledScopes[obj] then
            addEnabledEffect(obj)
          end
        else
          removeEnabledEffect(obj)
        end
      end)
    )

    if not obj:IsDescendantOf(workspace) and (if obj.Parent then not obj.Parent:HasTag("AllowEmitting") else false) then
      return
    end

    local function onEnabled(enabled: boolean?)
      if enabled == nil then
        enabled = attr.get(obj, "Enabled", true)
      end

      if enabled then
        local last = 0

        table.insert(
          tempScope,
          RunService.RenderStepped:Connect(function()
            local rate = attr.get(obj, "Rate", 5)
            local speed = attr.getState(obj, "SpeedOverride", 1)

            if speed == 0 then
              return
            end

            if os.clock() - last <= (1 / rate) / speed then
              return
            end

            last = os.clock()

            local emitScope = {}
            emitScope.depth = 0
            emitScope.effects = effects_service

            effectConfig.emit(obj, emitScope, shared_part_cache)

            utility.cleanupScope(emitScope)
          end)
        )
      else
        utility.cleanupScope(tempScope)
      end
    end

    table.insert(preEffectScope, attr.hook(obj, "Enabled", onEnabled))

    onEnabled()
  end

  for _, obj in CollectionService:GetTagged(utility.ENABLED_VFX_TAG) do
    addEnabledEffect(obj)
  end

  CollectionService:GetInstanceAddedSignal(utility.ENABLED_VFX_TAG):Connect(addEnabledEffect)
  CollectionService:GetInstanceRemovedSignal(utility.ENABLED_VFX_TAG):Connect(removeEnabledEffect)

  table.insert(scope, function()
    for _, effectScope in enabledScopes do
      utility.cleanupScope(effectScope)
    end
  end)
end

return enabled_effects
````

## s0413-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/services/texture_loader.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `ea12dcb97c22addcf40d5abbdf48e6cae2556d3dd325d21096e36e77440a3cf0`.

````lua
local CollectionService = game:GetService("CollectionService")

local ObjectCache = require("../obj/ObjectCache")

local types = require("../types")
local utility = require("../mod/utility")
local flipbook_common = require("../mod/common/flipbook")

local texture_loader = {}

function texture_loader.init(scope: types.scope)
  local template = Instance.new("Decal")

  local parent = Instance.new("Part")
  parent.Name = "DO_NOT_REMOVE_ForgeTextureCache"
  parent.Transparency = 1
  parent.Size = Vector3.zero
  parent.Archivable = false
  parent.Anchored = true
  parent.CanCollide = false
  parent.CanQuery = false
  parent.Locked = true
  parent.Parent = workspace.Terrain

  utility.protectParent(scope, parent)

  local texture_cache = ObjectCache.new(template, parent, {
    size = 120 * 3,
    on_free = function(item)
      item.value.Texture = ""
    end,
  })

  local preloadScopes = {}

  local function createLoader(
    ref: Instance,
    collectTextures: (add: (tex: string) -> ()) -> (),
    conns: ((run: () -> ()) -> { RBXScriptConnection })?
  )
    local loadScope = {} :: { any }
    local snapshotScope = {} :: { any }

    table.insert(loadScope, snapshotScope)

    local function refresh()
      utility.cleanupScope(snapshotScope)

      local function add(tex: string)
        if tex == "" then
          return
        end

        local d = texture_cache:get(tex)
        d.Texture = tex

        table.insert(snapshotScope, function()
          texture_cache:free(tex)
        end)
      end

      collectTextures(add)
    end

    refresh()

    if utility.PLUGIN_CONTEXT and conns then
      local run = utility.reboundfn(1, refresh)

      for _, connection in conns(run) do
        table.insert(loadScope, connection)
      end
    end

    preloadScopes[ref] = loadScope
  end

  local function loadTextures(ref: Instance)
    if ref:IsDescendantOf(workspace.Terrain) then
      return
    end

    if utility.isMeshVFX(ref) then
      local obj = ref:FindFirstChild("Start")

      if not obj or not obj:IsA("BasePart") then
        return
      end

      createLoader(ref, function(add)
        local decals, flipbooks = utility.getMeshDecals(ref :: Model, obj)

        for _, d in decals do
          add(typeof(d) ~= "string" and d.Texture or d)
        end

        for v, list in flipbooks do
          local prefix = flipbook_common.getTexturePrefix(ref)

          for _, id in list do
            add(`{prefix}{id}`)
          end
        end
      end, function(run)
        return {
          obj.DescendantAdded:Connect(run),
          obj.DescendantRemoving:Connect(run),
        }
      end)
    elseif ref:IsA("Beam") then
      createLoader(ref, function(add)
        add(ref.Texture)

        local flipbook = flipbook_common.getFlipbookData(ref)

        if flipbook then
          local prefix = flipbook_common.getTexturePrefix(ref)

          for _, id in flipbook do
            add(`{prefix}{id}`)
          end
        end
      end, function(run)
        return {
          ref:GetPropertyChangedSignal("Texture"):Connect(run),
          ref.AttributeChanged:Connect(run),
        }
      end)
    else
      createLoader(ref, function(add)
        local function check(obj: Instance)
          if obj:IsA("ParticleEmitter") then
            add(obj.Texture)
          end
        end

        check(ref)

        for _, obj in ref:GetDescendants() do
          check(obj)
        end
      end, function(run)
        return {
          ref.DescendantAdded:Connect(run),
          ref.DescendantRemoving:Connect(run),
        }
      end)
    end
  end

  for _, ref in CollectionService:GetTagged(utility.TEXTURE_LOAD_TAG) do
    loadTextures(ref)
  end

  CollectionService:GetInstanceAddedSignal(utility.TEXTURE_LOAD_TAG):Connect(loadTextures)
  CollectionService:GetInstanceRemovedSignal(utility.TEXTURE_LOAD_TAG):Connect(function(ref)
    local loadScope = preloadScopes[ref]

    if loadScope then
      utility.cleanupScope(loadScope)
      preloadScopes[ref] = nil
    end
  end)

  table.insert(scope, function()
    texture_cache:destroy()

    for _, loadScope in preloadScopes do
      utility.cleanupScope(loadScope)
    end
  end)
end

return texture_loader
````

## s0414-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ForgeVFX/types.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a97b12a97a8739405bebf185c781b7f9816f981fc0f72d49cc599c1b027538a5`.

````lua
local Promise = require("./pkg/Promise")
local ObjectCache = require("./obj/ObjectCache")

export type scope = { any } & {
  depth: number,
  effects: EffectsService,
}

export type EmitEnv = {
  Finished: typeof(Promise.resolve()),
}

export type ApiCaches = {
  shared_part: ObjectCache.ObjectCache,
}

export type EffectsService = {
  init: (api: Api) -> (),
  deinit: () -> (),

  emit: (depth: number, ...Instance) -> EmitEnv,
  emitNested: (part: Instance, depth: number) -> EmitEnv,
  emitFromFolder: (folder: Folder?, targetParent: Instance, depth: number) -> EmitEnv,
  emitOnFinish: (emitOnFinish: Folder?, targetParent: Instance, depth: number) -> EmitEnv,

  prepareEmitFolder: (obj: Instance, folderName: string, scope: scope) -> Folder?,
  prepareEmitOnFinish: (obj: Instance, scope: scope) -> Folder?,
}

export type Api = {
  setup: boolean,

  scope: { unknown },
  caches: ApiCaches,

  init: (params: any?) -> (),
  deinit: () -> (),

  emit: (vfxOrScale: number | Instance, ...Instance) -> EmitEnv,
  emitWithDepth: (depth: number, ...Instance) -> EmitEnv,
}

return {}
````

## s0415-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/InputActionService.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `664d666123df3d69f18535be67c3f8b2b87fa33053f90504c36bb7d28e69e1cb`.

````lua
--!strict

const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const Packages = script.Parent.Parent:WaitForChild("Packages")

const Config = require(script.Parent:WaitForChild("Config"))
const Signal = require(Packages:WaitForChild("Signal"))
const Trove = require(Packages:WaitForChild("Trove"))

const LocalPlayer = Players.LocalPlayer

const MoveKeys: { [Enum.KeyCode]: Vector3 } = {
	[Enum.KeyCode.W] = Vector3.new(0, 0, -1),
	[Enum.KeyCode.S] = Vector3.new(0, 0, 1),
	[Enum.KeyCode.A] = Vector3.new(-1, 0, 0),
	[Enum.KeyCode.D] = Vector3.new(1, 0, 0),
}

const InputActionService = {}
InputActionService.__index = InputActionService

export type InputActionService = typeof(setmetatable(
	{} :: {
		AscendHeld: boolean,
		DescendHeld: boolean,
		BoostHeld: boolean,
		BrakeHeld: boolean,
		Toggled: Signal.Signal<()>,
		BarrelRollTriggered: Signal.Signal<()>,
		MobileHoldTriggered: Signal.Signal<()>,
		MobileDoubleTap: Signal.Signal<()>,
		_LastToggleTime: number,
		_MobileHoldHeld: boolean,
		_MobileHoldStartTime: number,
		_MobileHoldConsumed: boolean,
		_LastTapTime: number,
		Trove: Trove.Trove,
	},
	InputActionService
))

const function CreateAction(
	Context: InputContext,
	Name: string,
	KeyCode: Enum.KeyCode,
	GamepadKeyCode: Enum.KeyCode
): InputAction
	const Action = Instance.new("InputAction")
	Action.Name = Name
	Action.Type = Enum.InputActionType.Bool
	Action.Parent = Context

	const KeyboardBinding = Instance.new("InputBinding")
	KeyboardBinding.Name = "Keyboard"
	KeyboardBinding.KeyCode = KeyCode
	KeyboardBinding.Parent = Action

	const GamepadBinding = Instance.new("InputBinding")
	GamepadBinding.Name = "Gamepad"
	GamepadBinding.KeyCode = GamepadKeyCode
	GamepadBinding.Parent = Action

	return Action
end

function InputActionService.new(Parent: Instance): InputActionService
	const self = setmetatable({}, InputActionService)

	self.AscendHeld = false
	self.DescendHeld = false
	self.BoostHeld = false
	self.BrakeHeld = false
	self._LastToggleTime = -math.huge
	self._MobileHoldHeld = false
	self._MobileHoldStartTime = -math.huge
	self._MobileHoldConsumed = false
	self._LastTapTime = -math.huge
	self.Trove = Trove.new()

	self.Toggled = self.Trove:Construct(Signal) :: Signal.Signal<()>
	self.BarrelRollTriggered = self.Trove:Construct(Signal) :: Signal.Signal<()>
	self.MobileHoldTriggered = self.Trove:Construct(Signal) :: Signal.Signal<()>
	self.MobileDoubleTap = self.Trove:Construct(Signal) :: Signal.Signal<()>

	const FlightContext = self.Trove:Construct(Instance, "InputContext") :: InputContext
	FlightContext.Name = "FlightContext"
	FlightContext.Enabled = true
	FlightContext.Parent = Parent

	const ToggleAction =
		CreateAction(FlightContext, "FlightToggle", Config.Inputs.ToggleKey, Config.Inputs.ToggleGamepadKey)
	const AscendAction =
		CreateAction(FlightContext, "FlightAscend", Config.Inputs.AscendKey, Config.Inputs.AscendGamepadKey)
	const DescendAction =
		CreateAction(FlightContext, "FlightDescend", Config.Inputs.DescendKey, Config.Inputs.DescendGamepadKey)
	const BoostAction =
		CreateAction(FlightContext, "FlightBoost", Config.Inputs.BoostKey, Config.Inputs.BoostGamepadKey)
	const BarrelRollAction = CreateAction(
		FlightContext,
		"FlightBarrelRoll",
		Config.Inputs.BarrelRollKey,
		Config.Inputs.BarrelRollGamepadKey
	)
	const BrakeAction =
		CreateAction(FlightContext, "FlightBrake", Config.Inputs.BrakeKey, Config.Inputs.BrakeGamepadKey)

	const MobileFlightStartAction = Instance.new("InputAction")
	MobileFlightStartAction.Name = "MobileFlightStart"
	MobileFlightStartAction.Type = Enum.InputActionType.Bool
	MobileFlightStartAction.Parent = FlightContext

	if UserInputService.TouchEnabled then
		task.spawn(function()
			const PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
			const TouchGui = PlayerGui:WaitForChild("TouchGui", 10)
			if not TouchGui then
				return
			end

			const JumpButton = TouchGui:FindFirstChild("JumpButton", true)
			if JumpButton and JumpButton:IsA("GuiButton") then
				const TouchBinding = Instance.new("InputBinding")
				TouchBinding.Name = "Touch"
				TouchBinding.UIButton = JumpButton
				TouchBinding.Parent = MobileFlightStartAction
			else
				warn("InputActionService: touchgui found but no jumpbutton inside, mobile flight will not trigger")
			end
		end)

		self.Trove:Connect(UserInputService.TouchTap, function(_Positions: { Vector2 }, GameProcessedEvent: boolean)
			if GameProcessedEvent then
				return
			end

			const Now = os.clock()

			if Now - self._LastTapTime <= Config.Inputs.MobileDoubleTapWindow then
				self._LastTapTime = -math.huge
				self.MobileDoubleTap:Fire()
			else
				self._LastTapTime = Now
				self.BarrelRollTriggered:Fire()
			end
		end)
	end

	self.Trove:Connect(ToggleAction.Pressed, function()
		if os.clock() - self._LastToggleTime < Config.Inputs.ToggleCooldown then
			return
		end

		self._LastToggleTime = os.clock()
		self.Toggled:Fire()
	end)

	self.Trove:Connect(AscendAction.Pressed, function()
		self.AscendHeld = true
	end)

	self.Trove:Connect(AscendAction.Released, function()
		self.AscendHeld = false
	end)

	self.Trove:Connect(DescendAction.Pressed, function()
		self.DescendHeld = true
	end)

	self.Trove:Connect(DescendAction.Released, function()
		self.DescendHeld = false
	end)

	self.Trove:Connect(BarrelRollAction.Pressed, function()
		self.BarrelRollTriggered:Fire()
	end)

	self.Trove:Connect(BrakeAction.Pressed, function()
		self.BrakeHeld = true
	end)

	self.Trove:Connect(BrakeAction.Released, function()
		self.BrakeHeld = false
	end)

	self.Trove:Connect(BoostAction.Pressed, function()
		self.BoostHeld = true
	end)

	self.Trove:Connect(BoostAction.Released, function()
		self.BoostHeld = false
	end)

	self.Trove:Connect(MobileFlightStartAction.Pressed, function()
		self._MobileHoldHeld = true
		self._MobileHoldStartTime = os.clock()
		self._MobileHoldConsumed = false
	end)

	self.Trove:Connect(MobileFlightStartAction.Released, function()
		self._MobileHoldHeld = false
		self._MobileHoldConsumed = false
	end)

	self.Trove:Connect(RunService.Heartbeat, function()
		if not self._MobileHoldHeld or self._MobileHoldConsumed then
			return
		end

		if os.clock() - self._MobileHoldStartTime < Config.Inputs.MobileFlightHoldDuration then
			return
		end

		self._MobileHoldConsumed = true
		self.MobileHoldTriggered:Fire()
	end)

	return self
end

function InputActionService.GetMoveVector(self: InputActionService): Vector3
	if UserInputService:GetFocusedTextBox() then
		return Vector3.zero
	end

	local Keyboard = Vector3.zero

	for Key, Direction in MoveKeys do
		if UserInputService:IsKeyDown(Key) then
			Keyboard += Direction
		end
	end

	if Keyboard.Magnitude > 1e-3 then
		return Keyboard.Unit
	end

	for _, Gamepad in UserInputService:GetConnectedGamepads() do
		for _, State in UserInputService:GetGamepadState(Gamepad) do
			if State.KeyCode ~= Enum.KeyCode.Thumbstick1 then
				continue
			end

			const Stick = Vector2.new(State.Position.X, State.Position.Y)

			if Stick.Magnitude > Config.Inputs.MoveDeadzone then
				return Vector3.new(Stick.X, 0, -Stick.Y)
			end
		end
	end

	const Character = LocalPlayer.Character
	const Humanoid = Character and Character:FindFirstChildWhichIsA("Humanoid")
	const CurrentCamera = workspace.CurrentCamera

	if Humanoid and CurrentCamera and Humanoid.MoveDirection.Magnitude > Config.Inputs.MoveDeadzone then
		const Relative = CurrentCamera.CFrame:VectorToObjectSpace(Humanoid.MoveDirection)
		return Vector3.new(Relative.X, 0, Relative.Z)
	end

	return Vector3.zero
end

function InputActionService.Destroy(self: InputActionService)
	self.Trove:Destroy()
end

return InputActionService
````

## s0416-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/Preload.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f4c6fd60ba6f8df3cd776d760e479cb96f2a281fedc47696b84c23c7d228215c`.

````lua
--!strict

const ContentProvider = game:GetService("ContentProvider")

const AnimationIDs = require(script.Parent:WaitForChild("AnimationIDs"))
const SoundIDs = require(script.Parent:WaitForChild("SoundIDs"))

const Flight = script.Parent.Parent

const Preload = {}

function Preload.Run()
	local PreloadList: { Instance } = {}
	local TempInstances: { Instance } = {}

	for _, Id in AnimationIDs do
		if Id == 0 then
			continue -- nothing assigned for this slot; don't preload id 0
		end

		const AnimationInstance = Instance.new("Animation")
		AnimationInstance.AnimationId = `rbxassetid://{Id}`
		table.insert(PreloadList, AnimationInstance)
		table.insert(TempInstances, AnimationInstance)
	end

	for _, Definition in SoundIDs do
		if Definition.Id == 0 then
			continue
		end

		const SoundInstance = Instance.new("Sound")
		SoundInstance.SoundId = `rbxassetid://{Definition.Id}`
		table.insert(PreloadList, SoundInstance)
		table.insert(TempInstances, SoundInstance)
	end

	const FX = game:GetService("ReplicatedStorage"):WaitForChild("FlightAssets"):FindFirstChild("FX")
	if FX then
		for _, Descendant in FX:GetDescendants() do
			table.insert(PreloadList, Descendant)
		end
	end

	const Screens = game:GetService("ReplicatedStorage"):WaitForChild("FlightAssets"):FindFirstChild("Screens")
	if Screens then
		for _, Descendant in Screens:GetDescendants() do
			table.insert(PreloadList, Descendant)
		end
	end

	const Success, Result = pcall(function()
		ContentProvider:PreloadAsync(PreloadList)
	end)

	for _, TempInstance in TempInstances do
		TempInstance:Destroy()
	end

	if not Success then
		warn(`Preload: PreloadAsync failed: {Result}`)
	end
end

return Preload
````

## s0417-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/ScreenEffect.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `cdd8dba157a5c41c81f2db7e6e618fed87c90fb92b714cabeca0b0fdb2b47aa6`.

````lua
const ReplicatedStorage = game:GetService("ReplicatedStorage")

const ForgeVFX = script.Parent.ForgeVFX

if not ForgeVFX then
	error("ScreenEffect: could not find ForgeVFX in ReplicatedStorage or alongside this module")
end

const Forge = require(ForgeVFX)
const effects = require(ForgeVFX.services.effects)

const ScreenEffect = {}
ScreenEffect.__index = ScreenEffect

function ScreenEffect.init()
	Forge.init()
end

function ScreenEffect.new(Depth: number, Object: Instance)
	const self = setmetatable({}, ScreenEffect)
	self.Depth = Depth
	self.SourceObject = Object
	self._active = false
	self._object = nil :: Instance?
	self._env = nil
	return self
end

function ScreenEffect.emit(Depth: number, Object: Instance)
	const self = ScreenEffect.new(Depth, Object)
	self:Start()
	return self
end

function ScreenEffect:FetchFolder()
	const function CreateFolder()
		const Folder = Instance.new("Folder")
		Folder.Name = "ScreenEffects"
		Folder.Parent = workspace
		return Folder
	end

	self.Folder = workspace:FindFirstChild("ScreenEffects") or CreateFolder()
	return self.Folder
end

function ScreenEffect:Start()
	if self._active then return end
	self._active = true

	self._object = self.SourceObject:Clone()
	self._object.Parent = self:FetchFolder()

	self._env = effects.emit(self.Depth, self._object)
end

function ScreenEffect:Stop()
	if not self._active then return end
	self._active = false

	if self._object and self._object.Parent then
		self._object:Destroy()
		self._object = nil
	end

	if self._env and self._env.Finished and self._env.Finished.cancel then
		self._env.Finished:cancel()
	end

	self._env = nil
end

ScreenEffect.init()

return ScreenEffect
````

## s0418-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/SoundHandler.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `17b9f671b89899861b72614efa088ddf39142ffcc9b15ca9d164db75917b714c`.

````lua
--!strict

const SoundIDs = require(script.Parent:WaitForChild("SoundIDs"))
const Util = require(script.Parent:WaitForChild("Util"))
const Log = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Log"))
const Trove = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Trove"))

const Logger = Log.new()

const function Warn(Message: string)
	Logger:AtWarning():Log(Message:lower())
end

const SoundHandler = {}
SoundHandler.__index = SoundHandler

export type SoundHandler = typeof(setmetatable(
	{} :: {
		Parent: BasePart,
		Definitions: { [string]: SoundIDs.SoundDefinition },
		Registry: { [string]: Sound },
		Trove: Trove.Trove,
	},
	SoundHandler
))

function SoundHandler.new(Parent: BasePart, Definitions: { [string]: SoundIDs.SoundDefinition }): SoundHandler
	const self = setmetatable({}, SoundHandler)

	self.Parent = Parent
	self.Definitions = Definitions
	self.Registry = {}
	self.Trove = Trove.new()

	for Name, Definition in Definitions do
		if Definition.Id == 0 then
			Warn(`sound "{Name}" has no asset id set, skipped`)
			continue
		end

		const SoundInstance = Util.CreateSound(Parent, Definition.Id, Definition.Volume, Definition.Looped, Definition.MaxDistance)
		SoundInstance.Name = `Flight{Name}`

		self.Registry[Name] = SoundInstance
		self.Trove:Add(SoundInstance)
	end

	return self
end

function SoundHandler.Get(self: SoundHandler, Name: string): Sound?
	return self.Registry[Name]
end

function SoundHandler.Play(self: SoundHandler, Name: string)
	const SoundInstance = self.Registry[Name]
	const Definition = self.Definitions[Name]

	if not SoundInstance or not Definition then
		Warn(`no sound registered under "{Name}"`)
		return
	end

	if not SoundInstance.IsLoaded then
		Warn(`sound "{Name}" is not loaded yet, id {Definition.Id} may be invalid or still downloading`)
	end

	Util.PlaySound(SoundInstance, Definition.PitchVariance)
end

function SoundHandler.Stop(self: SoundHandler, Name: string)
	const SoundInstance = self.Registry[Name]
	if SoundInstance then
		SoundInstance:Stop()
	end
end

function SoundHandler.Destroy(self: SoundHandler)
	self.Trove:Destroy()
	table.clear(self.Registry)
end

return SoundHandler
````

## s0419-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/SoundIDs.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `39f1a05aa439e8789304ef0749f379331026a8e13d4b20816a99af3d74381061`.

````lua
--!strict

export type SoundDefinition = {
	Id: number,
	Volume: number,
	PitchVariance: number?,
	MaxDistance: number?,
	Looped: boolean?,
}

export type SoundIDs = { [string]: SoundDefinition }

local SoundIDs: SoundIDs = {
	Wind = { Id = 596046130, Volume = 0.5, Looped = true, MaxDistance = 60 },
	Launch = { Id = 14950556619, Volume = 0.6 },
	Boost = { Id = 14950556619, Volume = 0.7 },
	Land = { Id = 14950556619, Volume = 0.45, PitchVariance = 0.06 },
}

return SoundIDs
````

## s0420-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/Trails.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d515c98e33026df857079e1e470343f50842845c3db0808b60521881e4012097`.

````lua
--!strict

const Log = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Log"))
const Trove = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Trove"))

const Logger = Log.new()

const function Warn(Message: string)
	Logger:AtWarning():Log(Message:lower())
end

const Template = game:GetService("ReplicatedStorage"):WaitForChild("FlightAssets"):WaitForChild("FX"):WaitForChild("FlightTrail") :: Attachment

const DefaultLimbs = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }

local R15Aliases: { [string]: { string } } = {
	["right arm"] = { "RightHand", "RightLowerArm", "RightUpperArm" },
	["left arm"] = { "LeftHand", "LeftLowerArm", "LeftUpperArm" },
	["right leg"] = { "RightFoot", "RightLowerLeg", "RightUpperLeg" },
	["left leg"] = { "LeftFoot", "LeftLowerLeg", "LeftUpperLeg" },
	["torso"] = { "UpperTorso", "LowerTorso" },
	["righthand"] = { "RightHand", "Right Arm" },
	["lefthand"] = { "LeftHand", "Left Arm" },
	["rightfoot"] = { "RightFoot", "Right Leg" },
	["leftfoot"] = { "LeftFoot", "Left Leg" },
	["rightlowerarm"] = { "RightLowerArm", "Right Arm" },
	["leftlowerarm"] = { "LeftLowerArm", "Left Arm" },
	["rightlowerleg"] = { "RightLowerLeg", "Right Leg" },
	["leftlowerleg"] = { "LeftLowerLeg", "Left Leg" },
	["uppertorso"] = { "UpperTorso", "Torso" },
	["lowertorso"] = { "LowerTorso", "Torso" },
}

const Trails = {}
Trails.__index = Trails

export type Trails = typeof(setmetatable(
	{} :: {
		Character: Model,
		Limbs: { string },
		Roots: { Attachment },
		AllTrails: { Trail },
		AllEmitters: { ParticleEmitter },
		Active: boolean,
		Sustained: boolean,
		BurstUntil: number,
		BurstTime: number,
		Trove: Trove.Trove,
		BurstTrove: Trove.Trove,
	},
	Trails
))

const function ResolveLimb(Character: Model, LimbName: string): BasePart?
	const Direct = Character:FindFirstChild(LimbName)
	if Direct and Direct:IsA("BasePart") then
		return Direct
	end

	for _, Candidate in R15Aliases[LimbName:lower()] or {} do
		const Part = Character:FindFirstChild(Candidate)
		if Part and Part:IsA("BasePart") then
			return Part
		end
	end

	return nil
end

const function BuildTrail(Limb: BasePart, OwnerTrove: Trove.Trove): (Attachment, { Trail }, { ParticleEmitter })
	const Clone = Template:Clone()
	Clone.Name = "FlightTrail"
	Clone.Parent = Limb

	local FoundTrails: { Trail } = {}
	local FoundEmitters: { ParticleEmitter } = {}

	for _, Descendant in Clone:GetDescendants() do
		if Descendant:IsA("Trail") then
			Descendant.Enabled = false
			table.insert(FoundTrails, Descendant)
		elseif Descendant:IsA("ParticleEmitter") then
			Descendant.Enabled = false
			table.insert(FoundEmitters, Descendant)
		end
	end

	OwnerTrove:Add(Clone)

	return Clone, FoundTrails, FoundEmitters
end

function Trails.new(Character: Model, Limbs: { string }?): Trails
	const self = setmetatable({}, Trails)

	self.Character = Character
	self.Limbs = Limbs or DefaultLimbs
	self.Roots = {}
	self.AllTrails = {}
	self.AllEmitters = {}
	self.Active = false
	self.Sustained = false
	self.BurstUntil = 0
	self.BurstTime = 0
	self.Trove = Trove.new()
	self.BurstTrove = self.Trove:Extend()

	for _, LimbName in self.Limbs do
		const Limb = ResolveLimb(Character, LimbName)

		if not Limb then
			Warn(`limb "{LimbName}" not found on {Character.Name}, skipped`)
			continue
		end

		const Root, LimbTrails, LimbEmitters = BuildTrail(Limb, self.Trove)
		table.insert(self.Roots, Root)

		for _, TrailInstance in LimbTrails do
			table.insert(self.AllTrails, TrailInstance)
		end

		for _, Emitter in LimbEmitters do
			table.insert(self.AllEmitters, Emitter)
		end
	end

	self.Trove:AttachToInstance(Character)

	return self
end

function Trails.SetEnabled(self: Trails, Enabled: boolean)
	for _, TrailInstance in self.AllTrails do
		TrailInstance.Enabled = Enabled
	end

	for _, Emitter in self.AllEmitters do
		Emitter.Enabled = Enabled
	end
end

function Trails.Refresh(self: Trails)
	const ShouldShow = self.Sustained or os.clock() < self.BurstUntil

	if self.Active == ShouldShow then
		return
	end

	self.Active = ShouldShow
	self:SetEnabled(ShouldShow)
end

function Trails.SetActive(self: Trails, Enabled: boolean)
	if self.Sustained == Enabled then
		return
	end

	self.Sustained = Enabled

	if Enabled then
		self.BurstTime = os.clock()
	end

	self:Refresh()
end

function Trails.Burst(self: Trails, Duration: number)
	self.BurstTrove:Clean()
	self.BurstTime = os.clock()
	self.BurstUntil = os.clock() + Duration
	self:Refresh()

	self.BurstTrove:Add(task.delay(Duration, function()
		self.BurstUntil = 0
		self:Refresh()
	end))
end

function Trails.Stop(self: Trails)
	self.BurstTrove:Clean()
	self.Sustained = false
	self.BurstUntil = 0
	self:Refresh()
end

function Trails.Destroy(self: Trails)
	self.Trove:Destroy()
	table.clear(self.Roots)
	table.clear(self.AllTrails)
	table.clear(self.AllEmitters)
end

return Trails
````

## s0421-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/Util.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `8b5461b835253855b2b1d5d03cac7997ebc07d75a5fd412994f1f1508c45c3d4`.

````lua
--!strict

const Shake = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Shake"))

const Util = {}

function Util.Flatten(Vector: Vector3): Vector3
	return Vector3.new(Vector.X, 0, Vector.Z)
end

function Util.RaycastDown(Origin: Vector3, Distance: number, Params: RaycastParams): boolean
	return workspace:Raycast(Origin, Vector3.new(0, -Distance, 0), Params) ~= nil
end

export type CameraShakeOptions = {
	Amplitude: number,
	Frequency: number,
	FadeInTime: number,
	FadeOutTime: number,
	Sustain: boolean?,
	PositionInfluence: Vector3,
	RotationInfluence: Vector3,
}

function Util.CreateCameraShake(Camera: Camera, Options: CameraShakeOptions): Shake.Shake
	const CameraShake = Shake.new()
	CameraShake.Amplitude = Options.Amplitude
	CameraShake.Frequency = Options.Frequency
	CameraShake.FadeInTime = Options.FadeInTime
	CameraShake.FadeOutTime = Options.FadeOutTime
	CameraShake.Sustain = Options.Sustain == true
	CameraShake.PositionInfluence = Options.PositionInfluence
	CameraShake.RotationInfluence = Options.RotationInfluence
	CameraShake:Start()
	CameraShake:BindToRenderStep(Shake.NextRenderName(), Enum.RenderPriority.Last.Value, function(Position, Rotation)
		Camera.CFrame = Camera.CFrame * CFrame.new(Position) * CFrame.Angles(Rotation.X, Rotation.Y, Rotation.Z)
	end)

	return CameraShake
end

function Util.CreateSound(Parent: Instance, Id: number, Volume: number, Looped: boolean?, MaxDistance: number?): Sound
	const SoundInstance = Instance.new("Sound")
	SoundInstance.SoundId = `rbxassetid://{Id}`
	SoundInstance.Volume = Volume
	SoundInstance.Looped = Looped == true
	SoundInstance.RollOffMaxDistance = MaxDistance or 120
	SoundInstance.Parent = Parent

	return SoundInstance
end

function Util.PlaySound(SoundInstance: Sound, PitchVariance: number?)
	if SoundInstance.Looped then
		if not SoundInstance.IsPlaying then
			SoundInstance:Play()
		end
		return
	end

	if PitchVariance then
		SoundInstance.PlaybackSpeed = 1 + (math.random() * 2 - 1) * PitchVariance
	end

	SoundInstance.TimePosition = 0
	SoundInstance:Play()
end

function Util.LoadAnimation(
	Animator: Animator,
	Id: number,
	Priority: Enum.AnimationPriority,
	Looped: boolean
): AnimationTrack?
	const AnimationInstance = Instance.new("Animation")
	AnimationInstance.AnimationId = `rbxassetid://{Id}`
	AnimationInstance.Parent = Animator

	const Success, Result = pcall(function()
		return Animator:LoadAnimation(AnimationInstance)
	end)

	if not Success then
		AnimationInstance:Destroy()
		return nil
	end

	const Track = Result :: AnimationTrack
	Track.Priority = Priority
	Track.Looped = Looped

	return Track
end

return Util
````

## s0422-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Modules/VFXReplication.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f1862cfa99c7eb52ae5d98dbf0b92580be67de80ef4f49cab40964d6d8cd0baa`.

````lua
--!strict

const Players = game:GetService("Players")
const ReplicatedStorage = game:GetService("ReplicatedStorage")

const Packages = script.Parent.Parent:WaitForChild("Packages")

const Config = require(script.Parent:WaitForChild("Config"))
const Trove = require(Packages:WaitForChild("Trove"))
const Trails = require(script.Parent:WaitForChild("Trails"))

const NetModule = ReplicatedStorage:WaitForChild("Net", 10)

if not NetModule then
	error("VFXReplication: ReplicatedStorage.Net is missing")
end

const Net = require(NetModule)

const _FlightAssets = ReplicatedStorage:WaitForChild("FlightAssets")

const FloatTemplate = _FlightAssets
	:WaitForChild("FX")
	:WaitForChild("FloatVFX")
	:WaitForChild("Attachment") :: Attachment

const FlyForwardTemplate = _FlightAssets:WaitForChild("FX"):WaitForChild("FlyForwardVFX") :: BasePart

const LocalPlayer = Players.LocalPlayer

const VFXReplication = {}

const Trail = {}
Trail.__index = Trail

type TrailEntry = {
	Character: Model,
	Trails: Trails.Trails,
}

export type Trail = typeof(setmetatable(
	{} :: {
		Limbs: { string },
		Entries: { [Player]: TrailEntry },
		LastSent: boolean,
		Trove: Trove.Trove,
	},
	Trail
))

const TrailSetRemote = "FlightTrailSet"
const TrailBurstRemote = "FlightTrailBurst"

function Trail.new(Limbs: { string }): Trail
	const self = setmetatable({}, Trail)

	self.Limbs = Limbs
	self.Entries = {}
	self.LastSent = false
	self.Trove = Trove.new()

	self.Trove:Add(Net:Connect(TrailBurstRemote, function(Player: Player, Duration: number)
		const Remote = self:_Resolve(Player)
		if Remote then
			Remote:Burst(Duration)
		end
	end))

	self.Trove:Connect(Players.PlayerRemoving, function(Player: Player)
		self:_Clear(Player)
	end)

	for _, Player in Players:GetPlayers() do
		self:_Observe(Player)
	end

	self.Trove:Connect(Players.PlayerAdded, function(Player: Player)
		self:_Observe(Player)
	end)

	return self
end

function Trail._Observe(self: Trail, Player: Player)
	if Player == LocalPlayer then
		return
	end

	const CharacterTrove = self.Trove:Extend()

	const function Bind(Character: Model)
		CharacterTrove:Clean()

		const function Sync()
			const Remote = self:_Resolve(Player)
			if Remote then
				Remote:SetActive(Character:GetAttribute(Config.VFX.TrailStateAttribute) == true)
			end
		end

		Sync()
		CharacterTrove:Connect(Character:GetAttributeChangedSignal(Config.VFX.TrailStateAttribute), Sync)
	end

	if Player.Character then
		Bind(Player.Character)
	end

	self.Trove:Connect(Player.CharacterAdded, Bind)
end

function Trail._Resolve(self: Trail, Player: Player): Trails.Trails?
	if typeof(Player) ~= "Instance" or not Player:IsA("Player") or Player == LocalPlayer then
		return nil
	end

	const Character = Player.Character
	if not Character or not Character.Parent then
		return nil
	end

	const Entry = self.Entries[Player]

	if Entry and Entry.Character == Character then
		return Entry.Trails
	end

	if Entry then
		Entry.Trails:Destroy()
	end

	const Built = Trails.new(Character, self.Limbs)
	self.Entries[Player] = { Character = Character, Trails = Built }

	return Built
end

function Trail._Clear(self: Trail, Player: Player)
	const Entry = self.Entries[Player]
	if not Entry then
		return
	end

	self.Entries[Player] = nil
	Entry.Trails:Destroy()
end

function Trail.SendActive(self: Trail, Enabled: boolean)
	if self.LastSent == Enabled then
		return
	end

	self.LastSent = Enabled
	Net:RemoteEvent(TrailSetRemote):FireServer(Enabled)
end

function Trail.SendBurst(self: Trail, Duration: number)
	Net:RemoteEvent(TrailBurstRemote):FireServer(Duration)
end

function Trail.Destroy(self: Trail)
	if self.LastSent then
		self.LastSent = false
		pcall(function()
			Net:RemoteEvent(TrailSetRemote):FireServer(false)
		end)
	end

	for Player in self.Entries do
		self:_Clear(Player)
	end

	self.Trove:Destroy()
end

VFXReplication.Trail = Trail

const Float = {}
Float.__index = Float

export type Float = typeof(setmetatable(
	{} :: {
		Entries: { [Player]: Attachment },
		LastSent: boolean,
		Trove: Trove.Trove,
	},
	Float
))

const FloatSetRemote = "FlightFloatVFXSet"

function Float.new(): Float
	const self = setmetatable({}, Float)

	self.Entries = {}
	self.LastSent = false
	self.Trove = Trove.new()

	self.Trove:Connect(Players.PlayerRemoving, function(Player: Player)
		self:_Clear(Player)
	end)

	for _, Player in Players:GetPlayers() do
		self:_Observe(Player)
	end

	self.Trove:Connect(Players.PlayerAdded, function(Player: Player)
		self:_Observe(Player)
	end)

	return self
end

function Float._Observe(self: Float, Player: Player)
	const CharacterTrove = self.Trove:Extend()

	const function Bind(Character: Model)
		CharacterTrove:Clean()

		const function Sync()
			self:_Set(Player, Character:GetAttribute(Config.VFX.FloatVFXStateAttribute) == true)
		end

		Sync()
		CharacterTrove:Connect(Character:GetAttributeChangedSignal(Config.VFX.FloatVFXStateAttribute), Sync)
	end

	if Player.Character then
		Bind(Player.Character)
	end

	self.Trove:Connect(Player.CharacterAdded, Bind)
end

function Float._Set(self: Float, Player: Player, Enabled: boolean)
	if typeof(Player) ~= "Instance" or not Player:IsA("Player") then
		return
	end

	const Existing = self.Entries[Player]

	if not Enabled then
		if Existing then
			self.Entries[Player] = nil
			Existing:Destroy()
		end
		return
	end

	if Existing and Existing.Parent then
		return
	end

	const Character = Player.Character
	const RootPart = Character and Character:FindFirstChild("HumanoidRootPart")
	if not RootPart or not RootPart:IsA("BasePart") then
		return
	end

	const Clone = FloatTemplate:Clone()
	Clone.Parent = RootPart
	self.Entries[Player] = Clone
end

function Float._Clear(self: Float, Player: Player)
	const Existing = self.Entries[Player]
	if not Existing then
		return
	end

	self.Entries[Player] = nil
	Existing:Destroy()
end

function Float.SendActive(self: Float, Enabled: boolean)
	if self.LastSent == Enabled then
		return
	end

	self.LastSent = Enabled
	Net:RemoteEvent(FloatSetRemote):FireServer(Enabled)
end

function Float.Destroy(self: Float)
	if self.LastSent then
		self.LastSent = false
		pcall(function()
			Net:RemoteEvent(FloatSetRemote):FireServer(false)
		end)
	end

	for Player in self.Entries do
		self:_Clear(Player)
	end

	self.Trove:Destroy()
end

VFXReplication.Float = Float

const FlyForward = {}
FlyForward.__index = FlyForward

export type FlyForward = typeof(setmetatable(
	{} :: {
		Entries: { [Player]: BasePart },
		LastSent: boolean,
		Trove: Trove.Trove,
	},
	FlyForward
))

const FlyForwardSetRemote = "FlightForwardVFXSet"

function FlyForward.new(): FlyForward
	const self = setmetatable({}, FlyForward)

	self.Entries = {}
	self.LastSent = false
	self.Trove = Trove.new()

	self.Trove:Connect(Players.PlayerRemoving, function(Player: Player)
		self:_Clear(Player)
	end)

	for _, Player in Players:GetPlayers() do
		self:_Observe(Player)
	end

	self.Trove:Connect(Players.PlayerAdded, function(Player: Player)
		self:_Observe(Player)
	end)

	return self
end

function FlyForward._Observe(self: FlyForward, Player: Player)
	const CharacterTrove = self.Trove:Extend()

	const function Bind(Character: Model)
		CharacterTrove:Clean()

		const function Sync()
			self:_Set(Player, Character:GetAttribute(Config.VFX.FlyForwardVFXStateAttribute) == true)
		end

		Sync()
		CharacterTrove:Connect(Character:GetAttributeChangedSignal(Config.VFX.FlyForwardVFXStateAttribute), Sync)
	end

	if Player.Character then
		Bind(Player.Character)
	end

	self.Trove:Connect(Player.CharacterAdded, Bind)
end

function FlyForward._Set(self: FlyForward, Player: Player, Enabled: boolean)
	if typeof(Player) ~= "Instance" or not Player:IsA("Player") then
		return
	end

	const Existing = self.Entries[Player]

	if not Enabled then
		if Existing then
			self.Entries[Player] = nil
			Existing:Destroy()
		end
		return
	end

	if Existing and Existing.Parent then
		return
	end

	const Character = Player.Character
	const RootPart = Character and Character:FindFirstChild("HumanoidRootPart")
	if not RootPart or not RootPart:IsA("BasePart") then
		return
	end

	const Clone = FlyForwardTemplate:Clone()
	Clone.Anchored = false
	Clone.CanCollide = false
	Clone.CanQuery = false
	Clone.CanTouch = false
	Clone.Massless = true
	Clone.CFrame = RootPart.CFrame * CFrame.new(0, 0, -Config.VFX.FlyForwardVFXDistance)
	Clone.Parent = RootPart

	const Weld = Instance.new("WeldConstraint")
	Weld.Part0 = RootPart
	Weld.Part1 = Clone
	Weld.Parent = Clone

	self.Entries[Player] = Clone
end

function FlyForward._Clear(self: FlyForward, Player: Player)
	const Existing = self.Entries[Player]
	if not Existing then
		return
	end

	self.Entries[Player] = nil
	Existing:Destroy()
end

function FlyForward.SendActive(self: FlyForward, Enabled: boolean)
	if self.LastSent == Enabled then
		return
	end

	self.LastSent = Enabled
	Net:RemoteEvent(FlyForwardSetRemote):FireServer(Enabled)
end

function FlyForward.Destroy(self: FlyForward)
	if self.LastSent then
		self.LastSent = false
		pcall(function()
			Net:RemoteEvent(FlyForwardSetRemote):FireServer(false)
		end)
	end

	for Player in self.Entries do
		self:_Clear(Player)
	end

	self.Trove:Destroy()
end

VFXReplication.FlyForward = FlyForward

return VFXReplication
````

## s0423-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Packages/Log.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c2de060998a31f5b2f5cf8bd1fd081bc4a92462f5a64410c47f9d6dbf7c64a0a`.

````lua
-- Log
-- Stephen Leitnick
-- April 20, 2021

--[[

	IMPORTANT: Only make one logger per script/module


	Log.Level { Trace, Debug, Info, Warning, Error, Fatal }
	Log.TimeUnit { Milliseconds, Seconds, Minutes, Hours, Days, Weeks, Months, Years }

	Constructor:

		logger = Log.new()


	Log:

		Basic logging at levels:

			logger:AtTrace():Log("Hello from trace")
			logger:AtDebug():Log("Hello from debug")
			logger:AtInfo():Log("Hello from info")
			logger:AtWarning():Log("Hello from warn")
			logger:AtError():Log("Hello from error")
			logger:AtFatal():Log("Hello from fatal")
			logger:At(Log.Level.Warning):Log("Warning!")


		Log every 10 logs:

			logger:AtInfo():Every(10):Log("Log this only every 10 times")


		Log at most every 3 seconds:

			logger:AtInfo():AtMostEvery(3, Log.TimeUnit.Seconds):Log("Hello there, but not too often!")


		Wrap the Log in a function:

			local log = logger:AtDebug():Wrap()
			log("Hello")


	--------------------------------------------------------------------------------------------------------------

	LogConfig: Create a LogConfig ModuleScript anywhere in ReplicatedStorage. The configuration lets developers
	tune the lowest logging level based on various environment conditions. The LogConfig will be automatically
	required and used to set the log level.

	To set the default configuration for all environments, simply return the log level from the LogConfig:

		return "Info"

	To set a configuration that is different while in Studio:

		return {
			Studio = "Debug";
			Other = "Warning"; -- "Other" can be anything other than Studio (e.g. could be named "Default")
		}

	Fine-tune between server and client:

		return {
			Studio = {
				Server = "Info";
				Client = "Debug";
			};
			Other = "Warning";
		}

	Fine-tune based on PlaceIds:

		return {
			Studio = {
				Server = "Info";
				Client = "Debug";
			};
			Other = {
				PlaceIds = {123456, 234567}
				Server = "Severe";
				Client = "Warning";
			};
		}

	Fine-tune based on GameIds:

		return {
			Studio = {
				Server = "Info";
				Client = "Debug";
			};
			Other = {
				GameIds = {123456, 234567}
				Server = "Severe";
				Client = "Warning";
			};
		}

	Example of full-scale config with multiple environments:

		return {
			Studio = {
				Server = "Debug";
				Client = "Debug";
			};
			Dev = {
				PlaceIds = {1234567};
				Server = "Info";
				Client = "Info";
			};
			Prod = {
				PlaceIds = {2345678};
				Server = "Severe";
				Client = "Warning";
			};
			Default = "Info";
		}

--]]

local IS_STUDIO = game:GetService("RunService"):IsStudio()
local IS_SERVER = game:GetService("RunService"):IsServer()

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local AnalyticsLogLevel = Enum.AnalyticsLogLevel

local player = (not IS_SERVER and Players.LocalPlayer or nil)

local configModule = game:GetService("ReplicatedStorage"):FindFirstChild("LogConfig", true)
local config = (configModule and require(configModule) or "Debug")

local logLevel = nil
local timeFunc = os.clock

local logLevels = {
	Trace = AnalyticsLogLevel.Trace.Value,
	Debug = AnalyticsLogLevel.Debug.Value,
	Info = AnalyticsLogLevel.Information.Value,
	Warning = AnalyticsLogLevel.Warning.Value,
	Error = AnalyticsLogLevel.Error.Value,
	Fatal = AnalyticsLogLevel.Fatal.Value,
}

local timeUnits = {
	Milliseconds = 0,
	Seconds = 1,
	Minutes = 2,
	Hours = 3,
	Days = 4,
	Weeks = 5,
	Months = 6,
	Years = 7,
}

local function ToSeconds(n, timeUnit)
	if timeUnit == timeUnits.Milliseconds then
		return n / 1000
	elseif timeUnit == timeUnits.Seconds then
		return n
	elseif timeUnit == timeUnits.Minutes then
		return n * 60
	elseif timeUnit == timeUnits.Hours then
		return n * 3600
	elseif timeUnit == timeUnits.Days then
		return n * 86400
	elseif timeUnit == timeUnits.Weeks then
		return n * 604800
	elseif timeUnit == timeUnits.Months then
		return n * 2592000
	elseif timeUnit == timeUnits.Years then
		return n * 31536000
	else
		error("Unknown time unit", 2)
	end
end

local function GetPlayerFromCustomData(customData)
	if type(customData) == "table" then
		local id = (customData.Player or customData.PlayerId)
		if id then
			return Players:GetPlayerByUserId(id)
		end
	end
	return nil
end

local FireAnalyticsLogEvent
if IS_STUDIO then
	FireAnalyticsLogEvent = function(_level, _message, _traceback, _customData) end
else
	FireAnalyticsLogEvent = function(level, message, traceback, customData)
		local success, err = pcall(function()
			local plr = (player or GetPlayerFromCustomData(customData))
			AnalyticsService:FireLogEvent(plr, level, message, { stackTrace = traceback }, customData)
		end)
		if not success then
			warn(err)
		end
	end
end

local LogItem = {}
LogItem.__index = LogItem

function LogItem.new(log, levelName, traceback, key)
	local self = setmetatable({
		_log = log,
		_traceback = traceback,
		_levelName = levelName,
		_modifiers = {
			Throw = false,
		},
		_key = key,
	}, LogItem)
	return self
end

function LogItem:_shouldLog(stats)
	if self._modifiers.Every and not stats:_checkAndIncrementCount(self._modifiers.Every) then
		return false
	end
	if self._modifiers.AtMostEvery and not stats:_checkLastTimestamp(timeFunc(), self._modifiers.AtMostEvery) then
		return false
	end
	return true
end

function LogItem:Every(n)
	self._modifiers.Every = n
	return self
end

function LogItem:AtMostEvery(n, timeUnit)
	self._modifiers.AtMostEvery = ToSeconds(n, timeUnit)
	return self
end

function LogItem:Throw()
	self._modifiers.Throw = true
	return self
end

function LogItem:Log(message, customData)
	local stats = self._log:_getLogStats(self._key)
	if not self:_shouldLog(stats) then
		return
	end
	if type(message) == "function" then
		local msg, data = message()
		message = msg
		if data ~= nil then
			customData = data
		end
	elseif type(message) == "table" then
		message = HttpService:JSONEncode(message)
	end
	stats:_setTimestamp(timeFunc())
	local logMessage = tostring(message)
	local logLevelNum = logLevels[self._levelName]
	FireAnalyticsLogEvent(logLevelNum, ("%s: %s"):format(self._log._name, message), self._traceback, customData)
	if self._modifiers.Throw then
		error(logMessage .. (customData and (" " .. HttpService:JSONEncode(customData)) or ""), 4)
	elseif logLevelNum < logLevels.Warning then
		print(logMessage, customData or "")
	else
		warn(logMessage, customData or "")
	end
end

function LogItem:Wrap()
	return function(...)
		self:Log(...)
	end
end

function LogItem:Assert(condition, ...)
	if condition then
		self:Throw():Log(...)
	end
end

local LogItemBlank = {}
LogItemBlank.__index = LogItemBlank
setmetatable(LogItemBlank, LogItem)

function LogItemBlank.new(...)
	local self = setmetatable(LogItem.new(...), LogItemBlank)
	return self
end

function LogItemBlank:Log()
	-- Do nothing
end

local LogStats = {}
LogStats.__index = LogStats

function LogStats.new()
	local self = setmetatable({}, LogStats)
	self._invocationCount = 0
	self._lastTimestamp = 0
	return self
end

function LogStats:_checkAndIncrementCount(rateLimit)
	local check = ((self._invocationCount % rateLimit) == 0)
	self._invocationCount += 1
	return check
end

function LogStats:_checkLastTimestamp(now, intervalSeconds)
	return ((now - self._lastTimestamp) >= intervalSeconds)
end

function LogStats:_setTimestamp(now)
	self._lastTimestamp = now
end

--[=[
	@class Log
	@server
	Log class for logging to the AnalyticsService (e.g. PlayFab). The API
	is based off of Google's [Flogger](https://google.github.io/flogger/)
	fluent logging API.

	```lua
	local Log = require(somewhere.Log)
	local logger = Log.new()

	-- Log a simple message:
	logger:AtInfo():Log("Hello world!")

	-- Log only every 3 messages:
	for i = 1,20 do
		logger:AtInfo():Every(3):Log("Hi there!")
	end

	-- Log only every 1 second:
	for i = 1,100 do
		logger:AtInfo():AtMostEvery(3, Log.TimeUnit.Seconds):Log("Hello!")
		task.wait(0.1)
	end

	-- Wrap the above example into a function:
	local log = logger:AtInfo():AtMostEvery(3, Log.TimeUnit.Seconds):Wrap()
	for i = 1,100 do
		log("Hello!")
		task.wait(0.1)
	end

	-- Assertion:
	logger:Assert(typeof(32) == "number", "Somehow 32 is no longer a number")
	```

	------------

	### LogConfig

	A LogConfig ModuleScript is expected to exist somewhere within ReplicatedStorage
	as well. This ModuleScript defines the behavior for the logger. If not found,
	the logger will default to the Debug log level for all operations.

	For instance, this could be a script located at `ReplicatedStorage.MyGameConfig.LogConfig`. There
	just needs to be some `LogConfig`-named ModuleScript within ReplicatedStorage.

	Below are a few examples of possible LogConfig ModuleScripts:

	```lua
	-- Set "Info" as default log level for all environments:
	return "Info"
	```

	```lua
	-- To set a configuration that is different while in Studio:
	return {
		Studio = "Debug";
		Other = "Warning"; -- "Other" can be anything other than Studio (e.g. could be named "Default")
	}
	```

	```lua
	-- Fine-tune between server and client:
	return {
		Studio = {
			Server = "Info";
			Client = "Debug";
		};
		Other = "Warning";
	}
	```

	```lua
	-- Fine-tune based on PlaceIds:
	return {
		Studio = {
			Server = "Info";
			Client = "Debug";
		};
		Other = {
			PlaceIds = {123456, 234567}
			Server = "Severe";
			Client = "Warning";
		};
	}
	```

	```lua
	-- Fine-tune based on GameIds:
	return {
		Studio = {
			Server = "Info";
			Client = "Debug";
		};
		Other = {
			GameIds = {123456, 234567}
			Server = "Severe";
			Client = "Warning";
		};
	}
	```

	```lua
	-- Example of full-scale config with multiple environments:
	return {
		Studio = {
			Server = "Debug";
			Client = "Debug";
		};
		Dev = {
			PlaceIds = {1234567};
			Server = "Info";
			Client = "Info";
		};
		Prod = {
			PlaceIds = {2345678};
			Server = "Severe";
			Client = "Warning";
		};
		Default = "Info";
	}
	```
]=]
local Log = {}
Log.__index = Log

--[=[
	@within Log
	@interface LogItem
	.Log (message: any, customData: table?) -- Log the message
	.Every (n: number) -- Log only every `n` times
	.AtMostEvery (n: number, timeUnit: TimeUnit) -- Log only every `n` `TimeUnit`
	.Throw () -- Throw an error
	.Wrap () -- Returns a function that can be called which will log out the given arguments
	.Assert (condition: boolean, args: ...) -- Assert the condition
]=]

--[=[
	@within Log
	@interface TimeUnit
	.Milliseconds number
	.Seeconds number
	.Minutes number
	.Hours number
	.Days number
	.Weeks number
	.Months number
	.Years number
]=]

--[=[
	@within Log
	@interface Level
	.Trace number
	.Debug number
	.Info number
	.Warning number
	.Error number
	.Fatal number
]=]

--[=[
	@within Log
	@prop TimeUnit TimeUnit
	@readonly
]=]

--[=[
	@within Log
	@prop Level Level
	@readonly
]=]

Log.TimeUnit = timeUnits
Log.Level = logLevels

Log.LevelNames = {}
for name, num in pairs(Log.Level) do
	Log.LevelNames[num] = name
end

--[=[
	@return Log
	Construct a new Log object.

	:::warning
	This should only be called once per script.
	:::
]=]
function Log.new()
	local self = setmetatable({}, Log)
	local name = debug.info(2, "s"):match("([^%.]-)$")
	self._name = name
	self._stats = {}
	return self
end

function Log:_getLogStats(key)
	local stats = self._stats[key]
	if not stats then
		stats = LogStats.new()
		self._stats[key] = stats
	end
	return stats
end

function Log:_at(level)
	local l, f = debug.info(3, "lf")
	local traceback = debug.traceback("Log", 3)
	local key = (tostring(l) .. tostring(f))
	if level < logLevel then
		return LogItemBlank.new(self, Log.LevelNames[level], traceback, key)
	else
		return LogItem.new(self, Log.LevelNames[level], traceback, key)
	end
end

--[=[
	@param level LogLevel
	@return LogItem
]=]
function Log:At(level)
	return self:_at(level)
end

--[=[
	@return LogItem
	Get a LogItem at the Trace log level.
]=]
function Log:AtTrace()
	return self:_at(Log.Level.Trace)
end

--[=[
	@return LogItem
	Get a LogItem at the Debug log level.
]=]
function Log:AtDebug()
	return self:_at(Log.Level.Debug)
end

--[=[
	@return LogItem
	Get a LogItem at the Info log level.
]=]
function Log:AtInfo()
	return self:_at(Log.Level.Info)
end

--[=[
	@return LogItem
	Get a LogItem at the Warning log level.
]=]
function Log:AtWarning()
	return self:_at(Log.Level.Warning)
end

--[=[
	@return LogItem
	Get a LogItem at the Error log level.
]=]
function Log:AtError()
	return self:_at(Log.Level.Error)
end

--[=[
	@return LogItem
	Get a LogItem at the Fatal log level.
]=]
function Log:AtFatal()
	return self:_at(Log.Level.Fatal)
end

--[=[
	@param condition boolean
	@param ... any
	Asserts the condition and then logs the following
	arguments at the Error level if the condition
	fails.
]=]
function Log:Assert(condition, ...)
	if not condition then
		self:_at(Log.Level.Error):Throw():Log(...)
	end
end

function Log:Destroy() end

function Log:__tostring()
	return ("Log<%s>"):format(self._name)
end

-- Determine log level:
do
	local function SetLogLevel(name)
		local n = name:lower()
		for levelName, level in pairs(Log.Level) do
			if levelName:lower() == n then
				if IS_STUDIO then
					local attr = (IS_SERVER and "LogLevel" or "LogLevelClient")
					local displayName = (n:sub(1, 1):upper() .. n:sub(2))
					if tostring(workspace:GetAttribute(attr) or "") ~= displayName then
						workspace:SetAttribute(attr, displayName)
					end
				end
				logLevel = level
				return
			end
		end
		error("Unknown log level: " .. tostring(name))
	end
	local configType = type(config)
	assert(
		configType == "table" or configType == "string",
		"LogConfig must return a table or a string; got " .. configType
	)
	if configType == "string" then
		SetLogLevel(config)
	else
		if IS_STUDIO and config.Studio then
			local studioConfigType = type(config.Studio)
			assert(
				studioConfigType == "table" or studioConfigType == "string",
				"LogConfig.Studio must be a table or a string; got " .. studioConfigType
			)
			if studioConfigType == "string" then
				-- Config for Studio:
				SetLogLevel(config.Studio)
			else
				-- Server/Client config for Studio:
				if IS_SERVER then
					local studioServerLevel = config.Studio.Server
					assert(
						type(studioServerLevel) == "string",
						"LogConfig.Studio.Server must be a string; got " .. type(studioServerLevel)
					)
					SetLogLevel(studioServerLevel)
				else
					local studioClientLevel = config.Studio.Client
					assert(
						type(studioClientLevel) == "string",
						"LogConfig.Studio.Client must be a string; got " .. type(studioClientLevel)
					)
					SetLogLevel(studioClientLevel)
				end
			end
		else
			local default = nil
			local numDefault = 0
			local set = false
			local setK = nil
			for k, specialConfig in pairs(config) do
				if k == "Studio" then
					continue
				end
				if type(specialConfig) == "string" then
					default = specialConfig
					numDefault += 1
				elseif type(specialConfig) == "table" then
					-- Check if config can be used if filtered by PlaceId or GameId:
					local canUse, fallthrough = false, false
					if type(specialConfig.PlaceId) == "number" then
						canUse = (specialConfig.PlaceId == game.PlaceId)
					elseif type(specialConfig.PlaceIds) == "table" then
						canUse = (table.find(specialConfig.PlaceIds, game.PlaceId) ~= nil)
					elseif type(specialConfig.GameId) == "number" then
						canUse = (specialConfig.GameId == game.GameId)
					elseif type(specialConfig.GameIds) == "table" then
						canUse = (table.find(specialConfig.GameIds, game.GameId) ~= nil)
					else
						canUse = true
						fallthrough = true
					end
					if not fallthrough then
						assert(
							not set,
							("More than one LogConfig mapping matched (%s and %s)"):format(setK or "", k or "")
						)
					end
					if canUse then
						if IS_SERVER then
							local serverLevel = specialConfig.Server
							assert(
								type(serverLevel) == "string",
								("LogConfig.%s.Server must be a string; got %s"):format(k, type(serverLevel))
							)
							SetLogLevel(serverLevel)
							set = true
							setK = k
						else
							local clientLevel = specialConfig.Client
							assert(
								type(clientLevel) == "string",
								("LogConfig.%s.Client must be a string; got %s"):format(k, type(clientLevel))
							)
							SetLogLevel(clientLevel)
							set = true
							setK = k
						end
					end
				else
					warn(("LogConfig.%s must be a table or a string; got %s"):format(k, typeof(specialConfig)))
				end
			end
			if numDefault > 1 then
				warn("Ambiguous default logging level")
			end
			if default and not set then
				SetLogLevel(default)
			end
		end
	end
	assert(type(logLevel) == "number", "LogLevel failed to be determined")
	if IS_STUDIO then
		local attr = (IS_SERVER and "LogLevel" or "LogLevelClient")
		workspace:GetAttributeChangedSignal(attr):Connect(function()
			SetLogLevel(workspace:GetAttribute(attr))
		end)
	end
end

return Log
````

## s0424-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Packages/Shake.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `20a395f69fab19b27f0eda9297685470d78b30167e916f371173d931a5cf508c`.

````lua
--!native

local RunService = game:GetService("RunService")

--[=[
	@within Shake
	@type UpdateCallbackFn () -> (position: Vector3, rotation: Vector3, completed: boolean)
]=]
type UpdateCallbackFn = () -> (Vector3, Vector3, boolean)

export type Shake = {
	Amplitude: number,
	Frequency: number,
	FadeInTime: number,
	FadeOutTime: number,
	SustainTime: number,
	Sustain: boolean,
	PositionInfluence: Vector3,
	RotationInfluence: Vector3,
	TimeFunction: () -> number,

	Start: (self: Shake) -> (),
	Stop: (self: Shake) -> (),
	IsShaking: (self: Shake) -> boolean,
	StopSustain: (self: Shake) -> (),
	Update: (self: Shake) -> (Vector3, Vector3, boolean),
	OnSignal: (
		self: Shake,
		signal: RBXScriptSignal,
		callback: (Vector3, Vector3, boolean) -> ()
	) -> RBXScriptConnection,
	BindToRenderStep: (self: Shake, name: string, priority: number, callback: (Vector3, Vector3, boolean) -> ()) -> (),
	Clone: (self: Shake) -> Shake,
	Destroy: (self: Shake) -> (),
}

local rng = Random.new()
local renderId = 0

--[=[
	@class Shake
	Create realistic shake effects, such as camera or object shakes.

	Creating a shake is very simple with this module. For every shake,
	simply create a shake instance by calling `Shake.new()`. From
	there, configure the shake however desired. Once configured,
	call `shake:Start()` and then bind a function to it with either
	`shake:OnSignal(...)` or `shake:BindToRenderStep(...)`.
	
	The shake will output its values to the connected function, and then
	automatically stop and clean up its connections once completed.

	Shake instances can be reused indefinitely. However, only one shake
	operation per instance can be running. If more than one is needed
	of the same configuration, simply call `shake:Clone()` to duplicate
	it.

	Example of a simple camera shake:
	```lua
	local priority = Enum.RenderPriority.Last.Value

	local shake = Shake.new()
	shake.FadeInTime = 0
	shake.Frequency = 0.1
	shake.Amplitude = 5
	shake.RotationInfluence = Vector3.new(0.1, 0.1, 0.1)

	shake:Start()
	shake:BindToRenderStep(Shake.NextRenderName(), priority, function(pos, rot, isDone)
		camera.CFrame *= CFrame.new(pos) * CFrame.Angles(rot.X, rot.Y, rot.Z)
	end)
	```

	Shakes will automatically stop once the shake has been completed. Shakes can
	also be used continuously if the `Sustain` property is set to `true`.

	## Fixing drift

	If you are not controlling the initial CFrame of the camera (i.e. using Roblox's camera scripts),
	then you might run into odd behavior with the above example. This is because Roblox's camera
	scripts are influenced by the current CFrame value of the camera. Thus, the shake effect causes
	odd side-effects, especially noticeable at higher FPS.

	The solution is to simply store the camera's CFrame before applying the shake CFrame, and then
	reapplying this stored CFrame value after rendering is complete (e.g. on Heartbeat).

	```lua
	local camCf: CFrame

	shake:BindToRenderStep(Shake.NextRenderName(), priority, function(pos, rot, isDone)
		-- Store the CFrame value that was set from Roblox's camera scripts:
		camCf = camera.CFrame

		camera.CFrame *= CFrame.new(pos) * CFrame.Angles(rot.X, rot.Y, rot.Z)
	end)

	RunService.Heartbeat:Connect(function()
		-- Reapply the camera script CFrame before they run again.
		-- Heartbeat runs AFTER Roblox has rendered, so it will not affect the camera this frame.
		camera.CFrame = camCf
	end)
	```

	## Configuration

	Here are some more helpful configuration examples:

	```lua
	local shake = Shake.new()

	-- The magnitude of the shake. Larger numbers means larger shakes.
	shake.Amplitude = 5

	-- The speed of the shake. Smaller frequencies mean faster shakes.
	shake.Frequency = 0.1

	 -- Fade-in time before max amplitude shake. Set to 0 for immediate shake.
	shake.FadeInTime = 0

	-- Fade-out time. Set to 0 for immediate cutoff.
	shake.FadeOutTime = 0

	-- How long the shake sustains full amplitude before fading out
	shake.SustainTime = 1

	-- Set to true to never end the shake. Call shake:StopSustain() to start the fade-out.
	shake.Sustain = true

	-- Multiplies against the shake vector to control the final amplitude of the position.
	-- Can be seen internally as: position = shakeVector * fadeInOut * positionInfluence
	shake.PositionInfluence = Vector3.one

	-- Multiplies against the shake vector to control the final amplitude of the rotation.
	-- Can be seen internally as: position = shakeVector * fadeInOut * rotationInfluence
	shake.RotationInfluence = Vector3.new(0.1, 0.1, 0.1)

	```
]=]
local Shake = {}
Shake.__index = Shake

--[=[
	@within Shake
	@prop Amplitude number
	Amplitude of the overall shake. For instance, an amplitude of `3` would mean the
	peak magnitude for the outputted shake vectors would be about `3`.

	Defaults to `1`.
]=]

--[=[
	@within Shake
	@prop Frequency number
	Frequency of the overall shake. This changes how slow or fast the
	shake occurs.

	Defaults to `1`.
]=]

--[=[
	@within Shake
	@prop FadeInTime number
	How long it takes for the shake to fade in, measured in seconds.

	Defaults to `1`.
]=]

--[=[
	@within Shake
	@prop FadeOutTime number
	How long it takes for the shake to fade out, measured in seconds.

	Defaults to `1`.
]=]

--[=[
	@within Shake
	@prop SustainTime number
	How long it takes for the shake sustains itself after fading in and
	before fading out.
	
	To sustain a shake indefinitely, set `Sustain`
	to `true`, and call the `StopSustain()` method to stop the sustain
	and fade out the shake effect.

	Defaults to `0`.
]=]

--[=[
	@within Shake
	@prop Sustain boolean
	If `true`, the shake will sustain itself indefinitely once it fades
	in. If `StopSustain()` is called, the sustain will end and the shake
	will fade out based on the `FadeOutTime`.

	Defaults to `false`.
]=]

--[=[
	@within Shake
	@prop PositionInfluence Vector3
	This is similar to `Amplitude` but multiplies against each axis
	of the resultant shake vector, and only affects the position vector.

	Defaults to `Vector3.one`.
]=]

--[=[
	@within Shake
	@prop RotationInfluence Vector3
	This is similar to `Amplitude` but multiplies against each axis
	of the resultant shake vector, and only affects the rotation vector.

	Defaults to `Vector3.one`.
]=]

--[=[
	@within Shake
	@prop TimeFunction () -> number
	The function used to get the current time. This defaults to
	`time` during runtime, and `os.clock` otherwise. Usually this
	will not need to be set, but it can be optionally configured
	if desired.
]=]

--[=[
	@return Shake
	Construct a new Shake instance.
]=]
function Shake.new(): Shake
	local self = setmetatable({}, Shake)

	self.Amplitude = 1
	self.Frequency = 1
	self.FadeInTime = 1
	self.FadeOutTime = 1
	self.SustainTime = 0
	self.Sustain = false
	self.PositionInfluence = Vector3.one
	self.RotationInfluence = Vector3.one
	self.TimeFunction = if RunService:IsRunning() then time else os.clock

	self._timeOffset = rng:NextNumber(-1e6, 1e6)
	self._startTime = 0
	self._running = false
	self._signalConnections = {}
	self._renderBindings = {}

	return self
end

--[=[
	Apply an inverse square intensity multiplier to the given vector based on the
	distance away from some source. This can be used to simulate shake intensity
	based on the distance the shake is occurring from some source.

	For instance, if the shake is caused by an explosion in the game, the shake
	can be calculated as such:

	```lua
	local function Explosion(positionOfExplosion: Vector3)

		local cam = workspace.CurrentCamera
		local renderPriority = Enum.RenderPriority.Last.Value

		local shake = Shake.new()
		-- Set shake properties here

		local function ExplosionShake(pos: Vector3, rot: Vector3)
			local distance = (cam.CFrame.Position - positionOfExplosion).Magnitude
			pos = Shake.InverseSquare(pos, distance)
			rot = Shake.InverseSquare(rot, distance)
			cam.CFrame *= CFrame.new(pos) * CFrame.Angles(rot.X, rot.Y, rot.Z)
		end

		shake:BindToRenderStep("ExplosionShake", renderPriority, ExplosionShake)

	end
	```
]=]
function Shake.InverseSquare(shake: Vector3, distance: number): Vector3
	if distance < 1 then
		distance = 1
	end
	local intensity = 1 / (distance * distance)
	return shake * intensity
end

--[=[
	Returns a unique render name for every call, which can
	be used with the `BindToRenderStep` method optionally.

	```lua
	shake:BindToRenderStep(Shake.NextRenderName(), ...)
	```
]=]
function Shake.NextRenderName(): string
	renderId += 1
	return ("__shake_%.4i__"):format(renderId)
end

--[=[
	Start the shake effect.

	:::note
	This **must** be called before calling `Update`. As such, it should also be
	called once before or after calling `OnSignal` or `BindToRenderStep` methods.
	:::
]=]
function Shake:Start()
	self._startTime = self.TimeFunction()
	self._running = true
end

--[=[
	Stops the shake effect. If using `OnSignal` or `BindToRenderStep`, those bound
	functions will be disconnected/unbound.

	`Stop` is automatically called when the shake effect is completed _or_ when the
	`Destroy` method is called.
]=]
function Shake:Stop()
	self._running = false

	for _, name in self._renderBindings do
		RunService:UnbindFromRenderStep(name)
	end
	table.clear(self._renderBindings)

	for _, conn in self._signalConnections do
		conn:Disconnect()
	end
	table.clear(self._signalConnections)
end

--[=[
	Returns `true` if the shake instance is currently running,
	otherwise returns `false`.
]=]
function Shake:IsShaking(): boolean
	return self._running
end

--[=[
	Schedules a sustained shake to stop. This works by setting the
	`Sustain` field to `false` and letting the shake effect fade out
	based on the `FadeOutTime` field.
]=]
function Shake:StopSustain()
	local now = self.TimeFunction()
	self.Sustain = false
	self.SustainTime = (now - self._startTime) - self.FadeInTime
end

--[=[
	Calculates the current shake vector. This should be continuously
	called inside a loop, such as `RunService.Heartbeat`. Alternatively,
	`OnSignal` or `BindToRenderStep` can be used to automatically call
	this function.

	Returns a tuple of three values:
	1. `position: Vector3` - Position shake offset
	2. `rotation: Vector3` - Rotation shake offset
	3. `completed: boolean` - Flag indicating if the shake is finished

	```lua
	local hb
	hb = RunService.Heartbeat:Connect(function()
		local offsetPosition, offsetRotation, isDone = shake:Update()
		if isDone then
			hb:Disconnect()
		end
		-- Use `offsetPosition` and `offsetRotation` here
	end)
	```
]=]
function Shake:Update(): (Vector3, Vector3, boolean)
	local done = false

	local now = self.TimeFunction()
	local dur = now - self._startTime

	local noiseInput = ((now + self._timeOffset) / self.Frequency) % 10000

	local multiplierFadeIn = 1
	local multiplierFadeOut = 1
	if dur < self.FadeInTime then
		-- Fade in
		multiplierFadeIn = dur / self.FadeInTime
	end
	if not self.Sustain and dur > self.FadeInTime + self.SustainTime then
		if self.FadeOutTime == 0 then
			done = true
		else
			-- Fade out
			multiplierFadeOut = 1 - (dur - self.FadeInTime - self.SustainTime) / self.FadeOutTime
			if not self.Sustain and dur >= self.FadeInTime + self.SustainTime + self.FadeOutTime then
				done = true
			end
		end
	end

	local offset = Vector3.new(
		math.noise(noiseInput, 0) / 2,
		math.noise(0, noiseInput) / 2,
		math.noise(noiseInput, noiseInput) / 2
	) * self.Amplitude * math.min(multiplierFadeIn, multiplierFadeOut)

	if done then
		self:Stop()
	end

	return self.PositionInfluence * offset, self.RotationInfluence * offset, done
end

--[=[
	@param signal Signal | RBXScriptSignal
	@param callbackFn UpdateCallbackFn
	@return Connection | RBXScriptConnection

	Bind the `Update` method to a signal. For instance, this can be used
	to connect to `RunService.Heartbeat`.

	All connections are cleaned up when the shake instance is stopped
	or destroyed.

	```lua
	local function SomeShake(pos: Vector3, rot: Vector3, completed: boolean)
		-- Shake
	end

	shake:OnSignal(RunService.Heartbeat, SomeShake)
	```
]=]
function Shake:OnSignal(signal, callbackFn: UpdateCallbackFn)
	local conn = signal:Connect(function()
		callbackFn(self:Update())
	end)

	table.insert(self._signalConnections, conn)

	return conn
end

--[=[
	@param name string -- Name passed to `RunService:BindToRenderStep`
	@param priority number -- Priority passed to `RunService:BindToRenderStep`
	@param callbackFn UpdateCallbackFn

	Bind the `Update` method to RenderStep.

	All bound functions are cleaned up when the shake instance is stopped
	or destroyed.

	```lua
	local renderPriority = Enum.RenderPriority.Camera.Value

	local function SomeShake(pos: Vector3, rot: Vector3, completed: boolean)
		-- Shake
	end

	shake:BindToRenderStep("SomeShake", renderPriority, SomeShake)
	```
]=]
function Shake:BindToRenderStep(name: string, priority: number, callbackFn: UpdateCallbackFn)
	RunService:BindToRenderStep(name, priority, function()
		callbackFn(self:Update())
	end)

	table.insert(self._renderBindings, name)
end

--[=[
	@return Shake
	Creates a new shake with identical properties as
	this one. This does _not_ clone over playing state,
	and thus the cloned instance will be in a stopped
	state.

	A use-case for using `Clone` would be to create a module
	with a list of shake presets. These presets can be cloned
	when desired for use. For instance, there might be presets
	for explosions, recoil, or earthquakes.

	```lua
	--------------------------------------
	-- Example preset module
	local ShakePresets = {}

	local explosion = Shake.new()
	-- Configure `explosion` shake here
	ShakePresets.Explosion = explosion

	return ShakePresets
	--------------------------------------

	-- Use the module:
	local ShakePresets = require(somewhere.ShakePresets)
	local explosionShake = ShakePresets.Explosion:Clone()
	```
]=]
function Shake:Clone()
	local shake = Shake.new()
	local cloneFields = {
		"Amplitude",
		"Frequency",
		"FadeInTime",
		"FadeOutTime",
		"SustainTime",
		"Sustain",
		"PositionInfluence",
		"RotationInfluence",
		"TimeFunction",
	}
	for _, field in cloneFields do
		shake[field] = self[field]
	end
	return shake
end

--[=[
	Alias for `Stop()`.
]=]
function Shake:Destroy()
	self:Stop()
end

return {
	new = Shake.new,
	InverseSquare = Shake.InverseSquare,
	NextRenderName = Shake.NextRenderName,
}
````

## s0425-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Packages/Signal.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a2c3a044ad291f1b8ea7d9ab38147d0ca8807c22532a45f31f33c79b89b74124`.

````lua
-- -----------------------------------------------------------------------------
--               Batched Yield-Safe Signal Implementation                     --
-- This is a Signal class which has effectively identical behavior to a       --
-- normal RBXScriptSignal, with the only difference being a couple extra      --
-- stack frames at the bottom of the stack trace when an error is thrown.     --
-- This implementation caches runner coroutines, so the ability to yield in   --
-- the signal handlers comes at minimal extra cost over a naive signal        --
-- implementation that either always or never spawns a thread.                --
--                                                                            --
-- License:                                                                   --
--   Licensed under the MIT license.                                          --
--                                                                            --
-- Authors:                                                                   --
--   stravant - July 31st, 2021 - Created the file.                           --
--   sleitnick - August 3rd, 2021 - Modified for Knit.                        --
-- -----------------------------------------------------------------------------

-- Signal types
export type Connection = {
	Disconnect: (self: Connection) -> (),
	Destroy: (self: Connection) -> (),
	Connected: boolean,
}

export type Signal<T...> = {
	Fire: (self: Signal<T...>, T...) -> (),
	FireDeferred: (self: Signal<T...>, T...) -> (),
	Connect: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	Once: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	DisconnectAll: (self: Signal<T...>) -> (),
	GetConnections: (self: Signal<T...>) -> { Connection },
	Destroy: (self: Signal<T...>) -> (),
	Wait: (self: Signal<T...>) -> T...,
}

-- The currently idle thread to run the next handler on
local freeRunnerThread = nil

-- Function which acquires the currently idle handler runner thread, runs the
-- function fn on it, and then releases the thread, returning it to being the
-- currently idle one.
-- If there was a currently idle runner thread already, that's okay, that old
-- one will just get thrown and eventually GCed.
local function acquireRunnerThreadAndCallEventHandler(fn, ...)
	local acquiredRunnerThread = freeRunnerThread
	freeRunnerThread = nil
	fn(...)
	-- The handler finished running, this runner thread is free again.
	freeRunnerThread = acquiredRunnerThread
end

-- Coroutine runner that we create coroutines of. The coroutine can be
-- repeatedly resumed with functions to run followed by the argument to run
-- them with.
local function runEventHandlerInFreeThread(...)
	acquireRunnerThreadAndCallEventHandler(...)
	while true do
		acquireRunnerThreadAndCallEventHandler(coroutine.yield())
	end
end

--[=[
	@within Signal
	@interface SignalConnection
	.Connected boolean
	.Disconnect (SignalConnection) -> ()

	Represents a connection to a signal.
	```lua
	local connection = signal:Connect(function() end)
	print(connection.Connected) --> true
	connection:Disconnect()
	print(connection.Connected) --> false
	```
]=]

-- Connection class
local Connection = {}
Connection.__index = Connection

function Connection:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false

	-- Unhook the node, but DON'T clear it. That way any fire calls that are
	-- currently sitting on this node will be able to iterate forwards off of
	-- it, but any subsequent fire calls will not hit it, and it will be GCed
	-- when no more fire calls are sitting on it.
	if self._signal._handlerListHead == self then
		self._signal._handlerListHead = self._next
	else
		local prev = self._signal._handlerListHead
		while prev and prev._next ~= self do
			prev = prev._next
		end
		if prev then
			prev._next = self._next
		end
	end
end

Connection.Destroy = Connection.Disconnect

-- Make Connection strict
setmetatable(Connection, {
	__index = function(_tb, key)
		error(("Attempt to get Connection::%s (not a valid member)"):format(tostring(key)), 2)
	end,
	__newindex = function(_tb, key, _value)
		error(("Attempt to set Connection::%s (not a valid member)"):format(tostring(key)), 2)
	end,
})

--[=[
	@within Signal
	@type ConnectionFn (...any) -> ()

	A function connected to a signal.
]=]

--[=[
	@class Signal

	A Signal is a data structure that allows events to be dispatched
	and observed.

	This implementation is a direct copy of the de facto standard, [GoodSignal](https://devforum.roblox.com/t/lua-signal-class-comparison-optimal-goodsignal-class/1387063),
	with some added methods and typings.

	For example:
	```lua
	local signal = Signal.new()

	-- Subscribe to a signal:
	signal:Connect(function(msg)
		print("Got message:", msg)
	end)

	-- Dispatch an event:
	signal:Fire("Hello world!")
	```
]=]
local Signal = {}
Signal.__index = Signal

--[=[
	Constructs a new Signal

	@return Signal
]=]
function Signal.new<T...>(): Signal<T...>
	local self = setmetatable({
		_handlerListHead = false,
		_proxyHandler = nil,
		_yieldedThreads = nil,
	}, Signal)

	return self
end

--[=[
	Constructs a new Signal that wraps around an RBXScriptSignal.

	@param rbxScriptSignal RBXScriptSignal -- Existing RBXScriptSignal to wrap
	@return Signal

	For example:
	```lua
	local signal = Signal.Wrap(workspace.ChildAdded)
	signal:Connect(function(part) print(part.Name .. " added") end)
	Instance.new("Part").Parent = workspace
	```
]=]
function Signal.Wrap<T...>(rbxScriptSignal: RBXScriptSignal): Signal<T...>
	assert(
		typeof(rbxScriptSignal) == "RBXScriptSignal",
		"Argument #1 to Signal.Wrap must be a RBXScriptSignal; got " .. typeof(rbxScriptSignal)
	)

	local signal = Signal.new()
	signal._proxyHandler = rbxScriptSignal:Connect(function(...)
		signal:Fire(...)
	end)

	return signal
end

--[=[
	Checks if the given object is a Signal.

	@param obj any -- Object to check
	@return boolean -- `true` if the object is a Signal.
]=]
function Signal.Is(obj: any): boolean
	return type(obj) == "table" and getmetatable(obj) == Signal
end

--[=[
	@param fn ConnectionFn
	@return SignalConnection

	Connects a function to the signal, which will be called anytime the signal is fired.
	```lua
	signal:Connect(function(msg, num)
		print(msg, num)
	end)

	signal:Fire("Hello", 25)
	```
]=]
function Signal:Connect(fn)
	local connection = setmetatable({
		Connected = true,
		_signal = self,
		_fn = fn,
		_next = false,
	}, Connection)

	if self._handlerListHead then
		connection._next = self._handlerListHead
		self._handlerListHead = connection
	else
		self._handlerListHead = connection
	end

	return connection
end

--[=[
	@deprecated v1.3.0 -- Use `Signal:Once` instead.
	@param fn ConnectionFn
	@return SignalConnection
]=]
function Signal:ConnectOnce(fn)
	return self:Once(fn)
end

--[=[
	@param fn ConnectionFn
	@return SignalConnection

	Connects a function to the signal, which will be called the next time the signal fires. Once
	the connection is triggered, it will disconnect itself.
	```lua
	signal:Once(function(msg, num)
		print(msg, num)
	end)

	signal:Fire("Hello", 25)
	signal:Fire("This message will not go through", 10)
	```
]=]
function Signal:Once(fn)
	local connection
	local done = false

	connection = self:Connect(function(...)
		if done then
			return
		end

		done = true
		connection:Disconnect()
		fn(...)
	end)

	return connection
end

function Signal:GetConnections()
	local items = {}

	local item = self._handlerListHead
	while item do
		table.insert(items, item)
		item = item._next
	end

	return items
end

-- Disconnect all handlers. Since we use a linked list it suffices to clear the
-- reference to the head handler.
--[=[
	Disconnects all connections from the signal.
	```lua
	signal:DisconnectAll()
	```
]=]
function Signal:DisconnectAll()
	local item = self._handlerListHead
	while item do
		item.Connected = false
		item = item._next
	end
	self._handlerListHead = false

	local yieldedThreads = rawget(self, "_yieldedThreads")
	if yieldedThreads then
		for thread in yieldedThreads do
			if coroutine.status(thread) == "suspended" then
				warn(debug.traceback(thread, "signal disconnected; yielded thread cancelled", 2))
				task.cancel(thread)
			end
		end
		table.clear(self._yieldedThreads)
	end
end

-- Signal:Fire(...) implemented by running the handler functions on the
-- coRunnerThread, and any time the resulting thread yielded without returning
-- to us, that means that it yielded to the Roblox scheduler and has been taken
-- over by Roblox scheduling, meaning we have to make a new coroutine runner.
--[=[
	@param ... any

	Fire the signal, which will call all of the connected functions with the given arguments.
	```lua
	signal:Fire("Hello")

	-- Any number of arguments can be fired:
	signal:Fire("Hello", 32, {Test = "Test"}, true)
	```
]=]
function Signal:Fire(...)
	local item = self._handlerListHead
	while item do
		if item.Connected then
			if not freeRunnerThread then
				freeRunnerThread = coroutine.create(runEventHandlerInFreeThread)
			end
			task.spawn(freeRunnerThread, item._fn, ...)
		end
		item = item._next
	end
end

--[=[
	@param ... any

	Same as `Fire`, but uses `task.defer` internally & doesn't take advantage of thread reuse.
	```lua
	signal:FireDeferred("Hello")
	```
]=]
function Signal:FireDeferred(...)
	local item = self._handlerListHead
	while item do
		local conn = item
		task.defer(function(...)
			if conn.Connected then
				conn._fn(...)
			end
		end, ...)
		item = item._next
	end
end

--[=[
	@return ... any
	@yields

	Yields the current thread until the signal is fired, and returns the arguments fired from the signal.
	Yielding the current thread is not always desirable. If the desire is to only capture the next event
	fired, using `Once` might be a better solution.
	```lua
	task.spawn(function()
		local msg, num = signal:Wait()
		print(msg, num) --> "Hello", 32
	end)
	signal:Fire("Hello", 32)
	```
]=]
function Signal:Wait()
	local yieldedThreads = rawget(self, "_yieldedThreads")
	if not yieldedThreads then
		yieldedThreads = {}
		rawset(self, "_yieldedThreads", yieldedThreads)
	end

	local thread = coroutine.running()
	yieldedThreads[thread] = true

	self:Once(function(...)
		yieldedThreads[thread] = nil

		if coroutine.status(thread) == "suspended" then
			task.spawn(thread, ...)
		end
	end)

	return coroutine.yield()
end

--[=[
	Cleans up the signal.

	Technically, this is only necessary if the signal is created using
	`Signal.Wrap`. Connections should be properly GC'd once the signal
	is no longer referenced anywhere. However, it is still good practice
	to include ways to strictly clean up resources. Calling `Destroy`
	on a signal will also disconnect all connections immediately.
	```lua
	signal:Destroy()
	```
]=]
function Signal:Destroy()
	self:DisconnectAll()

	local proxyHandler = rawget(self, "_proxyHandler")
	if proxyHandler then
		proxyHandler:Disconnect()
	end
end

-- Make signal strict
setmetatable(Signal, {
	__index = function(_tb, key)
		error(("Attempt to get Signal::%s (not a valid member)"):format(tostring(key)), 2)
	end,
	__newindex = function(_tb, key, _value)
		error(("Attempt to set Signal::%s (not a valid member)"):format(tostring(key)), 2)
	end,
})

return table.freeze({
	new = Signal.new,
	Wrap = Signal.Wrap,
	Is = Signal.Is,
})
````

## s0426-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Packages/Spring.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `9ed98ecff13288f8a196f9c3d6879752f6beac0bcb0b75eee2fce588d7417660`.

````lua
--!strict

--[=[
	@class Spring

	Simulates a critically damped spring. This is mostly just a wrapper around
	[`TweenService:SmoothDamp()`](https://create.roblox.com/docs/reference/engine/classes/TweenService#SmoothDamp).
]=]

local TweenService = game:GetService("TweenService")

local Spring = {}
Spring.__index = Spring

export type Spring<T> = typeof(setmetatable(
	{} :: {
		Current: T,
		Target: T,
		Velocity: T,
		SmoothTime: number,
		MaxSpeed: number,
	},
	Spring
))

--[=[
	Creates a new spring.

	The type `T` can be a `number`, `Vector2`, `Vector3`, or `CFrame`.

	@param initial T -- Initial value
	@param smoothTime number -- Approximate time it takes to reach target
	@param maxSpeed number -- Maximum speed (defaults to infinity)
]=]
function Spring.new<T>(initial: T, smoothTime: number, maxSpeed: number?): Spring<T>
	local self = setmetatable({
		Current = initial,
		Target = initial,
		Velocity = if typeof(initial) == "CFrame" then CFrame.identity else (initial :: any) * 0,
		SmoothTime = smoothTime,
		MaxSpeed = if maxSpeed ~= nil then maxSpeed else math.huge,
	}, Spring)

	return self
end

--[=[
	@within Spring
	@method Update

	Updates the spring. This method should be called continuously, even if the target value hasn't changed.

	```lua
	local newValue = spring:Update(dt)
	```

	@param deltaTime number
	@return T
]=]
function Spring.Update<T>(self: Spring<T>, dt: number): T
	self.Current, self.Velocity =
		TweenService:SmoothDamp(self.Current, self.Target, self.Velocity, self.SmoothTime, self.MaxSpeed, dt)

	return self.Current
end

--[=[
	@within Spring
	@method Impulse

	Impulses the spring.

	```lua
	spring:Impulse(rng:NextUnitVector() * 10)
	```

	@param velocity T
]=]
function Spring.Impulse<T>(self: Spring<T>, velocity: T)
	self.Velocity += velocity :: any
end

--[=[
	@within Spring
	@method Reset

	Resets the spring to the given value.

	@param value T
]=]
function Spring.Reset<T>(self: Spring<T>, value: T)
	self.Current = value
	self.Target = value
	self.Velocity = if typeof(self.Current) == "CFrame" then CFrame.identity else (self.Current :: any) * 0
end

return Spring
````

## s0427-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Packages/Trove.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `6037d12780509f4d7b6119c437b29918f230c2b90344247d591c58179ecef4b1`.

````lua
--!strict

local RunService = game:GetService("RunService")

export type Trove = {
	Extend: (self: Trove) -> Trove,
	Clone: <T>(self: Trove, instance: T & Instance) -> T,
	Construct: <T, A...>(self: Trove, class: Constructable<T, A...>, A...) -> T,
	Connect: (
		self: Trove,
		signal: SignalLike | SignalLikeMetatable | RBXScriptSignal,
		fn: (...any) -> ...any
	) -> ConnectionLike | ConnectionLikeMetatable,
	BindToRenderStep: (self: Trove, name: string, priority: number, fn: (dt: number) -> ()) -> (),
	AddPromise: <T>(self: Trove, promise: (T & PromiseLike) | (T & PromiseLikeMetatable)) -> T,
	Add: <T>(self: Trove, object: T & Trackable, cleanupMethod: string?) -> T,
	Remove: <T>(self: Trove, object: T & Trackable) -> boolean,
	Pop: <T>(self: Trove, object: T & Trackable) -> boolean,
	Clean: (self: Trove) -> (),
	WrapClean: (self: Trove) -> () -> (),
	AttachToInstance: (self: Trove, instance: Instance) -> RBXScriptConnection,
	Destroy: (self: Trove) -> (),
}

type TroveInternal = Trove & {
	_objects: { any },
	_cleaning: boolean,
	_findAndRemoveFromObjects: (self: TroveInternal, object: any, cleanup: boolean) -> boolean,
	_cleanupObject: (self: TroveInternal, object: any, cleanupMethod: string?) -> (),
}

--[=[
	@within Trove
	@type Trackable Instance | RBXScriptConnection | ConnectionLike | ConnectLikeMetatable | PromiseLike | PromiseLikeMetatable | thread | ((...any) -> ...any) | Destroyable | DestroyableMetatable | DestroyableLowercase | DestroyableLowercaseMetatable | Disconnectable | DisconnectableMetatable | DisconnectableLowercase | DisconnectableLowercaseMetatable | SignalLike | SignalLikeMetatable
	Represents all trackable objects by Trove.
]=]
export type Trackable =
	| Instance
	| RBXScriptConnection
	| ConnectionLike
	| ConnectionLikeMetatable
	| PromiseLike
	| PromiseLikeMetatable
	| thread
	| ((...any) -> ...any)
	| Destroyable
	| DestroyableMetatable
	| DestroyableLowercase
	| DestroyableLowercaseMetatable
	| Disconnectable
	| DisconectableMetatable
	| DisconnectableLowercase
	| DisconnectableLowercaseMetatable
	| SignalLike
	| SignalLikeMetatable

--[=[
	@within Trove
	@interface ConnectionLike
	.Connected boolean
	.Disconnect (self) -> ()
]=]
type ConnectionLike = {
	Connected: boolean,
	Disconnect: (self: ConnectionLike) -> (),
}

--[=[
	@within Trove
	@interface ConnectionLikeMetatable
	.Connected boolean
	.Disconnect (self) -> ()
	@tag Metatable
]=]
type ConnectionLikeMetatable = typeof(setmetatable(
	{},
	{} :: { Connected: boolean, Disconnect: (self: ConnectionLikeMetatable) -> () }
))

--[=[
	@within Trove
	@interface SignalLike
	.Connect (self, callback: (...any) -> ...any) -> ConnectionLike
	.Once (self, callback: (...any) -> ...any) -> ConnectionLike
]=]
type SignalLike = {
	Connect: (self: SignalLike, callback: (...any) -> ...any) -> ConnectionLike | ConnectionLikeMetatable,
	Once: (self: SignalLike, callback: (...any) -> ...any) -> ConnectionLike | ConnectionLikeMetatable,
}

--[=[
	@within Trove
	@interface SignalLikeMetatable
	.Connect (self, callback: (...any) -> ...any) -> ConnectionLike
	.Once (self, callback: (...any) -> ...any) -> ConnectionLike
	@tag Metatable
]=]
type SignalLikeMetatable = typeof(setmetatable(
	{},
	{} :: {
		Connect: (self: SignalLikeMetatable, callback: (...any) -> ...any) -> ConnectionLike | ConnectionLikeMetatable,
		Once: (self: SignalLikeMetatable, callback: (...any) -> ...any) -> ConnectionLike | ConnectionLikeMetatable,
	}
))

--[=[
	@within Trove
	@interface PromiseLike
	.getStatus (self) -> string
	.finally (self, callback: (...any) -> ...any) -> PromiseLike
	.cancel (self) -> ()
]=]
type PromiseLike = {
	getStatus: (self: PromiseLike) -> string,
	finally: (self: PromiseLike, callback: (...any) -> ...any) -> PromiseLike | PromiseLikeMetatable,
	cancel: (self: PromiseLike) -> (),
}

--[=[
	@within Trove
	@interface PromiseLikeMetatable
	.getStatus (self) -> string
	.finally (self, callback: (...any) -> ...any) -> PromiseLike
	.cancel (self) -> ()
	@tag Metatable
]=]
type PromiseLikeMetatable = typeof(setmetatable(
	{},
	{} :: {
		getStatus: (self: any) -> string,
		finally: (self: PromiseLikeMetatable, callback: (...any) -> ...any) -> PromiseLike | PromiseLikeMetatable,
		cancel: (self: PromiseLikeMetatable) -> (),
	}
))

--[=[
	@within Trove
	@type Constructable { new: (A...) -> T } | (A...) -> T
]=]
type Constructable<T, A...> = { new: (A...) -> T } | (A...) -> T

--[=[
	@within Trove
	@interface Destroyable
	.Destroy (self) -> ()
]=]
type Destroyable = {
	Destroy: (self: Destroyable) -> (),
}

--[=[
	@within Trove
	@interface DestroyableMetatable
	.Destroy (self) -> ()
	@tag Metatable
]=]
type DestroyableMetatable = typeof(setmetatable({}, {} :: { Destroy: (self: DestroyableMetatable) -> () }))

--[=[
	@within Trove
	@interface DestroyableLowercase
	.destroy (self) -> ()
]=]
type DestroyableLowercase = {
	destroy: (self: DestroyableLowercase) -> (),
}

--[=[
	@within Trove
	@interface DestroyableLowercaseMetatable
	.destroy (self) -> ()
	@tag Metatable
]=]
type DestroyableLowercaseMetatable = typeof(setmetatable(
	{},
	{} :: { destroy: (self: DestroyableLowercaseMetatable) -> () }
))

--[=[
	@within Trove
	@interface Disconnectable
	.Disconnect (self) -> ()
]=]
type Disconnectable = {
	Disconnect: (self: Disconnectable) -> (),
}

--[=[
	@within Trove
	@interface DisconectableMetatable
	.Disconnect (self) -> ()
	@tag Metatable
]=]
type DisconectableMetatable = typeof(setmetatable({}, {} :: { Disconnect: (self: DisconectableMetatable) -> () }))

--[=[
	@within Trove
	@interface DisconnectableLowercase
	.disconnect (self) -> ()
]=]
type DisconnectableLowercase = {
	disconnect: (self: DisconnectableLowercase) -> (),
}

--[=[
	@within Trove
	@interface DisconnectableLowercaseMetatable
	.disconnect (self) -> ()
	@tag Metatable
]=]
type DisconnectableLowercaseMetatable = typeof(setmetatable(
	{},
	{} :: { disconnect: (self: DisconnectableLowercaseMetatable) -> () }
))

local FN_MARKER = newproxy()
local THREAD_MARKER = newproxy()
local GENERIC_OBJECT_CLEANUP_METHODS = table.freeze({ "Destroy", "Disconnect", "destroy", "disconnect" })

local function getObjectCleanupFunction(object: any, cleanupMethod: string?)
	local t = typeof(object)

	if t == "function" then
		return FN_MARKER
	elseif t == "thread" then
		return THREAD_MARKER
	end

	if cleanupMethod then
		return cleanupMethod
	end

	if t == "Instance" then
		return "Destroy"
	elseif t == "RBXScriptConnection" then
		return "Disconnect"
	elseif t == "table" then
		for _, genericCleanupMethod in GENERIC_OBJECT_CLEANUP_METHODS do
			if typeof(object[genericCleanupMethod]) == "function" then
				return genericCleanupMethod
			end
		end
	end

	error(`failed to get cleanup function for object {t}: {object}`, 3)
end

local function assertPromiseLike(object: any)
	if
		typeof(object) ~= "table"
		or typeof(object.getStatus) ~= "function"
		or typeof(object.finally) ~= "function"
		or typeof(object.cancel) ~= "function"
	then
		error("did not receive a promise as an argument", 3)
	end
end

local function assertSignalLike(object: any)
	if
		typeof(object) ~= "RBXScriptSignal"
		and (typeof(object) ~= "table" or typeof(object.Connect) ~= "function" or typeof(object.Once) ~= "function")
	then
		error("did not receive a signal as an argument", 3)
	end
end

--[=[
	@class Trove
	A Trove is helpful for tracking any sort of object during
	runtime that needs to get cleaned up at some point.
]=]
local Trove = {}
Trove.__index = Trove

--[=[
	@return Trove
	Constructs a Trove object.

	```lua
	local trove = Trove.new()
	```
]=]
function Trove.new(): Trove
	local self = setmetatable({}, Trove)

	self._objects = {}
	self._cleaning = false

	return (self :: any) :: Trove
end

--[=[
	@method Add
	@within Trove
	@param object any -- Object to track
	@param cleanupMethod string? -- Optional cleanup name override
	@return object: any
	Adds an object to the trove. Once the trove is cleaned or
	destroyed, the object will also be cleaned up.

	The following types are accepted (e.g. `typeof(object)`):

	| Type | Cleanup |
	| ---- | ------- |
	| `Instance` | `object:Destroy()` |
	| `RBXScriptConnection` | `object:Disconnect()` |
	| `function` | `object()` |
	| `thread` | `task.cancel(object)` |
	| `table` | `object:Destroy()` _or_ `object:Disconnect()` _or_ `object:destroy()` _or_ `object:disconnect()` |
	| `table` with `cleanupMethod` | `object:<cleanupMethod>()` |

	Returns the object added.

	```lua
	-- Add a part to the trove, then destroy the trove,
	-- which will also destroy the part:
	local part = Instance.new("Part")
	trove:Add(part)
	trove:Destroy()

	-- Add a function to the trove:
	trove:Add(function()
		print("Cleanup!")
	end)
	trove:Destroy()

	-- Standard cleanup from table:
	local tbl = {}
	function tbl:Destroy()
		print("Cleanup")
	end
	trove:Add(tbl)

	-- Custom cleanup from table:
	local tbl = {}
	function tbl:DoSomething()
		print("Do something on cleanup")
	end
	trove:Add(tbl, "DoSomething")
	```
]=]
function Trove.Add(self: TroveInternal, object: Trackable, cleanupMethod: string?): any
	if self._cleaning then
		error("cannot call trove:Add() while cleaning", 2)
	end

	local cleanup = getObjectCleanupFunction(object, cleanupMethod)
	table.insert(self._objects, { object, cleanup })

	return object
end

--[=[
	@method Clone
	@within Trove
	@return Instance
	Clones the given instance and adds it to the trove. Shorthand for
	`trove:Add(instance:Clone())`.

	```lua
	local clonedPart = trove:Clone(somePart)
	```
]=]
function Trove.Clone(self: TroveInternal, instance: Instance): Instance
	if self._cleaning then
		error("cannot call trove:Clone() while cleaning", 2)
	end

	return self:Add(instance:Clone())
end

--[=[
	@method Construct
	@within Trove
	@param class { new(Args...) -> T } | (Args...) -> T
	@param ... Args...
	@return T
	Constructs a new object from either the
	table or function given.

	If a table is given, the table's `new`
	function will be called with the given
	arguments.

	If a function is given, the function will
	be called with the given arguments.

	The result from either of the two options
	will be added to the trove.

	This is shorthand for `trove:Add(SomeClass.new(...))`
	and `trove:Add(SomeFunction(...))`.

	```lua
	local Signal = require(somewhere.Signal)

	-- All of these are identical:
	local s = trove:Construct(Signal)
	local s = trove:Construct(Signal.new)
	local s = trove:Construct(function() return Signal.new() end)
	local s = trove:Add(Signal.new())

	-- Even Roblox instances can be created:
	local part = trove:Construct(Instance, "Part")
	```
]=]
function Trove.Construct<T, A...>(self: TroveInternal, class: Constructable<T, A...>, ...: A...)
	if self._cleaning then
		error("Cannot call trove:Construct() while cleaning", 2)
	end

	local object = nil
	local t = type(class)
	if t == "table" then
		object = (class :: any).new(...)
	elseif t == "function" then
		object = (class :: any)(...)
	end

	return self:Add(object)
end

--[=[
	@method Connect
	@within Trove
	@param signal RBXScriptSignal
	@param fn (...: any) -> ()
	@return RBXScriptConnection
	Connects the function to the signal, adds the connection
	to the trove, and then returns the connection.

	This is shorthand for `trove:Add(signal:Connect(fn))`.

	```lua
	trove:Connect(workspace.ChildAdded, function(instance)
		print(instance.Name .. " added to workspace")
	end)
	```
]=]
function Trove.Connect(
	self: TroveInternal,
	signal: SignalLike | SignalLikeMetatable | RBXScriptSignal,
	fn: (...any) -> ...any
)
	if self._cleaning then
		error("Cannot call trove:Connect() while cleaning", 2)
	end
	assertSignalLike(signal)

	local confirmedSignal = signal :: SignalLike

	return self:Add(confirmedSignal:Connect(fn))
end

--[=[
	@method Once
	@within Trove
	@param signal RBXScriptSignal
	@param fn (...: any) -> ()
	@return RBXScriptConnection
	Connects the function to the signal using the `Once`
	method, adds the connection to the trove, and then
	returns the connection.

	This is shorthand for `trove:Add(signal:Once(fn))`.

	```lua
	trove:Connect(workspace.ChildAdded, function(instance)
		print(instance.Name .. " added to workspace")
	end)
	```
]=]
function Trove.Once(
	self: TroveInternal,
	signal: SignalLike | SignalLikeMetatable | RBXScriptSignal,
	fn: (...any) -> ...any
)
	if self._cleaning then
		error("Cannot call trove:Connect() while cleaning", 2)
	end
	assertSignalLike(signal)

	local confirmedSignal = signal :: SignalLike

	local conn
	conn = confirmedSignal:Once(function(...)
		fn(...)
		self:Pop(conn)
	end)

	return self:Add(conn)
end

--[=[
	@method BindToRenderStep
	@within Trove
	@param name string
	@param priority number
	@param fn (dt: number) -> ()
	Calls `RunService:BindToRenderStep` and registers a function in the
	trove that will call `RunService:UnbindFromRenderStep` on cleanup.

	```lua
	trove:BindToRenderStep("Test", Enum.RenderPriority.Last.Value, function(dt)
		-- Do something
	end)
	```
]=]
function Trove.BindToRenderStep(self: TroveInternal, name: string, priority: number, fn: (dt: number) -> ())
	if self._cleaning then
		error("cannot call trove:BindToRenderStep() while cleaning", 2)
	end

	RunService:BindToRenderStep(name, priority, fn)

	self:Add(function()
		RunService:UnbindFromRenderStep(name)
	end)
end

--[=[
	@method AddPromise
	@within Trove
	@param promise Promise
	@return Promise
	Gives the promise to the trove, which will cancel the promise if the trove is cleaned up or if the promise
	is removed. The exact promise is returned, thus allowing chaining.

	```lua
	trove:AddPromise(doSomethingThatReturnsAPromise())
		:andThen(function()
			print("Done")
		end)
	-- Will cancel the above promise (assuming it didn't resolve immediately)
	trove:Clean()

	local p = trove:AddPromise(doSomethingThatReturnsAPromise())
	-- Will also cancel the promise
	trove:Remove(p)
	```

	:::caution Promise v4 Only
	This is only compatible with the [roblox-lua-promise](https://eryn.io/roblox-lua-promise/) library, version 4.
	:::
]=]
function Trove.AddPromise(self: TroveInternal, promise: PromiseLike | PromiseLikeMetatable)
	if self._cleaning then
		error("cannot call trove:AddPromise() while cleaning", 2)
	end
	assertPromiseLike(promise)
	local confirmedPromise = promise :: PromiseLike

	if confirmedPromise:getStatus() == "Started" then
		confirmedPromise:finally(function()
			if self._cleaning then
				return
			end
			self:_findAndRemoveFromObjects(confirmedPromise, false)
		end)

		self:Add(confirmedPromise, "cancel")
	end

	return confirmedPromise
end

--[=[
	@method Remove
	@within Trove
	@param object any
	Removes the object from the Trove and cleans it up. To remove without
	cleaning, use the `Pop` method instead.

	```lua
	local part = Instance.new("Part")
	trove:Add(part)
	trove:Remove(part) -- Part is destroyed
	```
]=]
function Trove.Remove(self: TroveInternal, object: Trackable): boolean
	if self._cleaning then
		error("cannot call trove:Remove() while cleaning", 2)
	end

	return self:_findAndRemoveFromObjects(object, true)
end

--[=[
	@method Pop
	@within Trove
	@param object any
	Removes the object from the Trove, but does _not_ clean it up. To
	clean up the object on removal, use the `Remove` method instead.

	```lua
	local part = Instance.new("Part")
	trove:Add(part)
	trove:Pop(part)
	trove:Clean() -- Part is NOT destroyed
	```
]=]
function Trove.Pop(self: TroveInternal, object: Trackable): boolean
	if self._cleaning then
		error("cannot call trove:Pop() while cleaning", 2)
	end

	return self:_findAndRemoveFromObjects(object, false)
end

--[=[
	@method Extend
	@within Trove
	@return Trove
	Creates and adds another trove to itself. This is just shorthand
	for `trove:Construct(Trove)`. This is useful for contexts where
	the trove object is present, but the class itself isn't.

	:::note
	This does _not_ clone the trove. In other words, the objects in the
	trove are not given to the new constructed trove. This is simply to
	construct a new Trove and add it as an object to track.
	:::

	```lua
	local trove = Trove.new()
	local subTrove = trove:Extend()

	trove:Clean() -- Cleans up the subTrove too
	```
]=]
function Trove.Extend(self: TroveInternal)
	if self._cleaning then
		error("cannot call trove:Extend() while cleaning", 2)
	end

	return self:Construct(Trove)
end

--[=[
	@method Clean
	@within Trove
	Cleans up all objects in the trove. This is
	similar to calling `Remove` on each object
	within the trove. The ordering of the objects
	removed is _not_ guaranteed.

	```lua
	trove:Clean()
	```
]=]
function Trove.Clean(self: TroveInternal)
	if self._cleaning then
		return
	end

	self._cleaning = true

	for _, obj in self._objects do
		self:_cleanupObject(obj[1], obj[2])
	end

	table.clear(self._objects)
	self._cleaning = false
end

--[=[
	@method WrapClean
	@within Trove
	Returns a function that wraps the trove's `Clean()`
	method. Calling the returned function will clean up
	the trove.

	This is often useful in contexts where functions
	are the primary mode for cleaning up an environment,
	such as in many "observer" patterns.

	```lua
	local cleanup = trove:WrapClean()

	-- Sometime later...
	cleanup()
	```

	```lua
	-- Common observer pattern example:
	someObserver(function()
		local trove = Trove.new()
		-- Foo
		return trove:WrapClean()
	end)
	```
]=]
function Trove.WrapClean(self: TroveInternal)
	return function()
		self:Clean()
	end
end

function Trove._findAndRemoveFromObjects(self: TroveInternal, object: any, cleanup: boolean): boolean
	local objects = self._objects

	for i, obj in objects do
		if obj[1] == object then
			local n = #objects
			objects[i] = objects[n]
			objects[n] = nil

			if cleanup then
				self:_cleanupObject(obj[1], obj[2])
			end

			return true
		end
	end

	return false
end

function Trove._cleanupObject(_self: TroveInternal, object: any, cleanupMethod: string?)
	if cleanupMethod == FN_MARKER then
		task.spawn(object)
	elseif cleanupMethod == THREAD_MARKER then
		pcall(task.cancel, object)
	else
		object[cleanupMethod](object)
	end
end

--[=[
	@method AttachToInstance
	@within Trove
	@param instance Instance
	@return RBXScriptConnection
	Attaches the trove to a Roblox instance. Once this
	instance is removed from the game (parent or ancestor's
	parent set to `nil`), the trove will automatically
	clean up.

	This inverses the ownership of the Trove object, and should
	only be used when necessary. In other words, the attached
	instance dictates when the trove is cleaned up, rather than
	the trove dictating the cleanup of the instance.

	:::caution
	Will throw an error if `instance` is not a descendant
	of the game hierarchy.
	:::

	```lua
	trove:AttachToInstance(somePart)
	trove:Add(function()
		print("Cleaned")
	end)

	-- Destroying the part will cause the trove to clean up, thus "Cleaned" printed:
	somePart:Destroy()
	```
]=]
function Trove.AttachToInstance(self: TroveInternal, instance: Instance)
	if self._cleaning then
		error("cannot call trove:AttachToInstance() while cleaning", 2)
	elseif not instance:IsDescendantOf(game) then
		error("instance is not a descendant of the game hierarchy", 2)
	end

	return self:Connect(instance.Destroying, function()
		self:Destroy()
	end)
end

--[=[
	@method Destroy
	@within Trove
	Alias for `trove:Clean()`.

	```lua
	trove:Destroy()
	```
]=]
function Trove.Destroy(self: TroveInternal)
	self:Clean()
end

return {
	new = Trove.new,
}
````

## s0428-part-1

Path: `StarterPlayer/StarterCharacterScripts/Flight/Scripts/Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `a507e461ec51e0b71ad2784e178a590bcd75b7f4c3199bb9aab7f228f0bef7cc`.

````lua
--!strict

const Players = game:GetService("Players")
const ReplicatedStorage = game:GetService("ReplicatedStorage")

const Flight = script.Parent.Parent
const Modules = Flight:WaitForChild("Modules")

const Config = require(Modules:WaitForChild("Config"))
const Net = require(ReplicatedStorage:WaitForChild("Net"))

const Character = script:FindFirstAncestorWhichIsA("Model")

if not Character then
	return
end

const Owner = Players:GetPlayerFromCharacter(Character)

if not Owner then
	return
end

const SetRemote = "FlightTrailSet"
const BurstRemote = "FlightTrailBurst"
const FloatVFXSetRemote = "FlightFloatVFXSet"
const ForwardVFXSetRemote = "FlightForwardVFXSet"

local IsActive = false
local IsFloatVFXActive = false
local IsForwardVFXActive = false

const function CreateRateLimiter(): () -> boolean
	local EventCount = 0
	local WindowStart = os.clock()

	return function(): boolean
		const Now = os.clock()

		if Now - WindowStart >= 1 then
			WindowStart = Now
			EventCount = 1
			return true
		end

		EventCount += 1

		return EventCount <= Config.VFX.TrailMaxEventsPerSecond
	end
end

const TrailRateLimit = CreateRateLimiter()
const BurstRateLimit = CreateRateLimiter()
const FloatRateLimit = CreateRateLimiter()
const ForwardRateLimit = CreateRateLimiter()

Character:SetAttribute(Config.VFX.TrailStateAttribute, false)
Character:SetAttribute(Config.VFX.FloatVFXStateAttribute, false)
Character:SetAttribute(Config.VFX.FlyForwardVFXStateAttribute, false)

Net:Connect(SetRemote, function(Player: Player, Enabled: any)
	if Player ~= Owner then
		return
	end

	if typeof(Enabled) ~= "boolean" or not TrailRateLimit() then
		return
	end

	if IsActive == Enabled then
		return
	end

	IsActive = Enabled
	Character:SetAttribute(Config.VFX.TrailStateAttribute, Enabled)
end)

Net:Connect(FloatVFXSetRemote, function(Player: Player, Enabled: any)
	if Player ~= Owner then
		return
	end

	if typeof(Enabled) ~= "boolean" or not FloatRateLimit() then
		return
	end

	if IsFloatVFXActive == Enabled then
		return
	end

	IsFloatVFXActive = Enabled
	Character:SetAttribute(Config.VFX.FloatVFXStateAttribute, Enabled)
end)

Net:Connect(ForwardVFXSetRemote, function(Player: Player, Enabled: any)
	if Player ~= Owner then
		return
	end

	if typeof(Enabled) ~= "boolean" or not ForwardRateLimit() then
		return
	end

	if IsForwardVFXActive == Enabled then
		return
	end

	IsForwardVFXActive = Enabled
	Character:SetAttribute(Config.VFX.FlyForwardVFXStateAttribute, Enabled)
end)

Net:Connect(BurstRemote, function(Player: Player, Duration: any)
	if Player ~= Owner then
		return
	end

	if typeof(Duration) ~= "number" or Duration ~= Duration then
		return
	end

	if Duration <= 0 or Duration > Config.VFX.TrailMaxBurstDuration then
		return
	end

	if not BurstRateLimit() then
		return
	end

	Net:RemoteEvent(BurstRemote):FireAllClients(Owner, Duration)
end)

const Humanoid = Character:FindFirstChildWhichIsA("Humanoid")

if Humanoid then
	Humanoid.Died:Once(function()
		if IsActive then
			IsActive = false
			Character:SetAttribute(Config.VFX.TrailStateAttribute, false)
		end

		if IsFloatVFXActive then
			IsFloatVFXActive = false
			Character:SetAttribute(Config.VFX.FloatVFXStateAttribute, false)
		end

		if IsForwardVFXActive then
			IsForwardVFXActive = false
			Character:SetAttribute(Config.VFX.FlyForwardVFXStateAttribute, false)
		end
	end)
end
````

## s0429-part-1

Path: `StarterPlayer/StarterCharacterScripts/R6FlightPose.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `c76f45e6905515b508a6a723d480460a94a638719a5755d1f58b221c6037df7f`.

````lua
-- v336 (Tab): skipped for rigs with their own flight animations (attribute SOPCustomFlight, the Seraph).
-- R6FlightPose — applies a flight pose while the character is flying. Works on BOTH
-- R6 and R15: it poses whichever joints the rig actually has (no upload needed).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local plr = Players.LocalPlayer

local ANGLES = {
	["Right Arm"] = Vector3.new(-62, 0, -20),
	["RightUpperArm"] = Vector3.new(-62, 0, -20),
	["Left Arm"]  = Vector3.new(-62, 0, 20),
	["LeftUpperArm"] = Vector3.new(-62, 0, 20),
	["Right Leg"] = Vector3.new(16, 0, -3),
	["RightUpperLeg"] = Vector3.new(16, 0, -3),
	["Left Leg"]  = Vector3.new(16, 0, 3),
	["LeftUpperLeg"] = Vector3.new(16, 0, 3),
	["Head"]      = Vector3.new(-10, 0, 0),
}

local function buildState(char)
	-- Works on BOTH rig types:
	--   R6  = Motor6D joints (override C0)
	--   R15 = AnimationConstraint joints (override Transform, Avatar Joint Upgrade)
	local state = { joints = {}, t = 0, rig = "?" }
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then
			local off = ANGLES[d.Part1.Name]
			if off then state.joints[d] = { kind = "motor", base = d.C0, offset = off } end
		elseif d:IsA("AnimationConstraint") then
			local off = ANGLES[d.Parent and d.Parent.Name or ""]
			if off then state.joints[d] = { kind = "anim", base = d.Transform, offset = off } end
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then state.rig = (hum.RigType == Enum.HumanoidRigType.R15) and "R15" or "R6" end
	return state
end

local function applyPose(state, alpha)
	for joint, info in pairs(state.joints) do
		if joint.Parent then
			local o = info.offset
			local rot = CFrame.Angles(math.rad(o.X*alpha), math.rad(o.Y*alpha), math.rad(o.Z*alpha))
			if info.kind == "motor" then joint.C0 = info.base * rot else joint.Transform = info.base * rot end
		end
	end
end

local function restorePose(state)
	for joint, info in pairs(state.joints) do
		if joint.Parent then
			if info.kind == "motor" then joint.C0 = info.base else joint.Transform = info.base end
		end
	end
end

local state = nil

local function bind(char)
	if state then restorePose(state) end
	state = buildState(char)
end

if plr.Character then bind(plr.Character) end
plr.CharacterAdded:Connect(bind)

RunService.RenderStepped:Connect(function(dt)
	if not state then return end
	local char = plr.Character
	if not char then return end
	local target = (char:GetAttribute("Flying") == true) and 1 or 0
	-- v336: a rig with its own flight animations (the Seraph: FlyIdle / FlyForward / TakeOff, played by the Flight system) is posed
	-- by them; this procedural pose would add on top (arms raised twice), so it stays at rest for that rig
	if char:GetAttribute("SOPCustomFlight") == true then target = 0 end
	state.t = state.t + (target - state.t) * math.clamp(dt * 7, 0, 1)
	if math.abs(state.t - target) < 0.005 then state.t = target end
	if state.t <= 0.001 then
		if target == 0 then restorePose(state) end
	else
		applyPose(state, state.t)
	end
end)
````

