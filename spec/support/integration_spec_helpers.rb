# frozen_string_literal: true

# Helpers shared across :js system specs - the steps more than one of them walks, and the
# browser behavior Capybara doesn't abstract across drivers, which is implemented for the
# Playwright driver via its raw page (see spec/support/capybara.rb).
module IntegrationSpecHelpers
  # Turn on touch emulation, which is what makes `(pointer: coarse)` match, so
  # touch-only styles render (Playwright's emulate_media doesn't cover pointer).
  # The session is left attached -- the browser context is recreated between examples,
  # which is teardown enough.
  def emulate_touch_device
    page.driver.with_playwright_page do |playwright_page|
      session = playwright_page.context.new_cdp_session(playwright_page)
      session.send_message("Emulation.setTouchEmulationEnabled", params: {enabled: true, maxTouchPoints: 1})
    end
  end

  # The zone Intl reports, so the time localizer writes it to the timezone cookie on the
  # next page load. Attached like emulate_touch_device's.
  def emulate_timezone(timezone)
    page.driver.with_playwright_page do |playwright_page|
      session = playwright_page.context.new_cdp_session(playwright_page)
      session.send_message("Emulation.setTimezoneOverride", params: {timezoneId: timezone})
    end
  end

  # Resize for this example only -- the browser context is recreated between
  # examples, so the configured viewport comes back on its own.
  def resize_window(width:, height:)
    page.driver.with_playwright_page { |playwright_page| playwright_page.set_viewport_size(width:, height:) }
  end

  # The colors an element paints right now, for comparing one state against another.
  # A node script binds the element to `this` on this driver -- an (el) => arrow returns
  # nil, which would compare equal to itself and assert nothing.
  #
  # No box-shadow: pressing an element focuses it, so its focus ring would tell every
  # pressed state apart from its hover no matter what the colors do.
  def computed_colors(element)
    element.evaluate_script("[getComputedStyle(this).backgroundColor, getComputedStyle(this).color, getComputedStyle(this).borderTopColor, getComputedStyle(this).textDecorationLine, getComputedStyle(this).fontWeight]")
  end

  # The ring an element wears right now — box-shadow is how Tailwind draws one.
  def computed_ring(element)
    element.evaluate_script("getComputedStyle(this).boxShadow")
  end

  # Everything a state can change about how an element looks, for telling states apart
  def state_of(element)
    [computed_colors(element), computed_ring(element)]
  end

  SETTLE_JS = <<~JS
    Promise.race([
      new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)))
        .then(() => Promise.all(this.getAnimations().map((animation) => animation.finished.catch(() => {})))),
      new Promise((resolve) => setTimeout(resolve, arguments[0]))
    ])
  JS

  # Block until an element's transitions and animations have finished, for anything that
  # measures what a state change left behind -- a measurement taken the instant the state
  # changes reads the value it's transitioning *from*, which makes an assertion that
  # nothing changed pass no matter what the CSS says. Two frames for the new style to
  # apply and create the transitions, so a state that transitions nothing costs only those.
  #
  # Prefer this to a fixed sleep, which has to be as long as the slowest case and is still
  # wrong when something outruns it. `cap` is the ceiling rather than the wait: `finished`
  # rejects on a cancelled transition and never settles for an infinite animation, and the
  # cap is what stops either hanging the example.
  def settle_animations(element, cap: 400)
    element.evaluate_script(SETTLE_JS, cap)
  end

  # Point at an element and hold the mouse down, yielding at each state so the caller
  # can measure. Capybara can hover but has no press-and-hold, and :active is only
  # reachable by actually holding the button down, the way a rider does.
  #
  # Each yield is outside the driver block on purpose: Capybara's evaluate_script
  # returns nil while the raw page is checked out, which silently turns a caller's
  # measurement into nil == nil. The mouse holds its state between blocks.
  def hover_then_press(element, cap: 400)
    box = element.native.bounding_box
    x, y = box["x"] + box["width"] / 2, box["y"] + box["height"] / 2
    move_mouse(element, cap:) { |mouse| mouse.move(x, y) }
    yield :hover
    move_mouse(element, cap:, &:down)
    yield :press
    move_mouse(element, cap:) { |mouse| mouse.up.tap { mouse.move(0, 0) } }
  end

  def drag_select(element, past:)
    box = element.native.bounding_box
    middle = box["y"] + box["height"] / 2
    page.driver.with_playwright_page do |playwright_page|
      playwright_page.mouse.move(box["x"] + 2, middle)
      playwright_page.mouse.down
      playwright_page.mouse.move(box["x"] + box["width"] + past, middle, steps: 12)
      playwright_page.mouse.up
    end
  end

  def browser_cookie_value(name)
    page.driver.with_playwright_page do |playwright_page|
      playwright_page.context.cookies.find { |cookie| cookie["name"] == name }&.fetch("value")
    end
  end

  # fill_in that says so when the text misses, for the fields wait_for_details_step's
  # comment describes: a focus change between fill's two round trips inserts it at the
  # caret of whatever was focused before, leaving this field empty and that one holding
  # both values. Nothing fails there, so it surfaces pages away at whatever reads either
  # field next. Only for a value that round-trips unchanged - a field the page rewrites
  # (strip-inputs, a formatter) never matches, and would read as the fill having missed.
  def fill_in_verified(locator, with:, wait: 1)
    fill_in(locator, with:)
    fill_in(locator, with:) unless has_field?(locator, with:, wait:)
    expect(page).to have_field(locator, with:)
  end

  # Type into a field with real keystrokes. Capybara's `set`/`fill_in` go through
  # Playwright's fill, which dispatches only an `input` event; JS that opens on
  # keydown (e.g. hotwire_combobox's async dropdown) needs real key events. A combobox
  # typed into before its controller connects never searches, so that waits first.
  # has_ancestor? because matches_css? can't ask this: it resolves against the field's parent,
  # and Playwright scopes a selector to its root, so an ancestor above that never matches.
  def type_into(locator, text)
    field = locator.is_a?(Capybara::Node::Element) ? locator : find(locator)
    wait_for_stimulus("hw-combobox") if field.has_ancestor?("[data-controller~='hw-combobox']", wait: 0)
    field.set("")
    field.send_keys(text)
    field
  end

  # Both steps animate, and a click waits for its target to settle before it lands -- that
  # wait is Capybara's 2s default. Callers assert their own landing, which differs for an
  # organization member.
  def sign_in(user)
    using_wait_time(10) do
      visit new_session_path
      fill_in "Email", with: user.email
      click_button "Continue"
      fill_in "Password", with: "testthisthing7$"
      click_button "Log in"
      # Step 1 posts to identify_session_path, so being off new_session_path is already
      # true here - this button is what a failed sign-in re-renders
      expect(page).to have_no_button("Log in")
    end
  end

  # The gear toggles the submenu through shared-blocks--navbar, so a click landing before
  # that controller connects is swallowed with nothing on the page to say so
  def open_settings_menu
    wait_for_stimulus("shared-blocks--navbar")
    find("button[aria-label='Settings']").click
  end

  def sign_out
    open_settings_menu
    click_link "Log out"
    expect(page).to have_content("Logged out")
  end

  # Below the sidebar's mobile breakpoint the nav is an overlay the hamburgler opens through
  # shared-blocks--org-sidebar, so a click landing before that controller connects is
  # swallowed the way open_settings_menu's is, leaving `within` on a nav that never opened.
  # 10s because what's waited on is a module fetch: of this sequence's two call sites, the
  # one already wrapped in using_wait_time(10) is the one that wasn't failing.
  def open_org_sidebar(wait: 10)
    wait_for_stimulus("shared-blocks--org-sidebar", timeout: wait)
    find("#org_sidebar_hamburgler").click
    expect(page).to have_css("#org_sidebar_nav", wait:)
  end

  # revised/init.coffee hands the legacy form-well's selects to selectize, which hides the
  # <select> behind a control of its own -- so `select` can't reach them
  def selectize_for(selector)
    find(selector, visible: :all)
      .find(:xpath, "./following-sibling::div[contains(@class, 'selectize-control')][1]")
  end

  def pick_selectize(selector, text) = pick_within_selectize(selectize_for(selector), text)

  # Takes the control rather than a selector, for the ones reached by their wrapper
  def pick_within_selectize(control, text)
    control.find(".selectize-input").click
    control.find(".selectize-dropdown-content .option", text:, wait: 5).click
  end

  # A remote-autocomplete selectize (the manufacturer fields) fetches its options, so the
  # match is worth waiting longer for
  def pick_remote_selectize(selector, text)
    control = selectize_for(selector)
    control.find(".selectize-input").click
    type_into(control.find(".selectize-input input"), text)
    control.find(".selectize-dropdown-content .option", text:, wait: 10).click
  end

  # fill_in focuses the field, then sends its text a round trip later - so a controller
  # connecting in between lands the text in the field filled just before. This covers the
  # connect; fill_in_verified covers a fill racing anything that arrives after it
  def wait_for_details_step(wait: Capybara.default_max_wait_time)
    expect(page).to have_content("Add your bike", wait:)
    expect(page).to have_css("input[name='bike[frame_model]']:focus", wait:)
    wait_for_stimulus(timeout: wait)
  end

  # Stimulus lazy loads controller modules, so a rendered page can have none of them
  # connected yet -- a combobox filters no options, a restored draft reaches no listener.
  # `every` is vacuously true on a document that has parsed no [data-controller] at all,
  # so name the one being waited for and the wait covers it arriving as well as connecting
  def wait_for_stimulus(identifier = nil, timeout: Capybara.default_max_wait_time)
    wait_for(timeout:) do
      page.evaluate_script(<<~JS)
        [...document.querySelectorAll('[data-controller]')].every((element) =>
          element.dataset.controller.split(' ').filter(Boolean).every((identifier) =>
            window.Stimulus?.getControllerForElementAndIdentifier(element, identifier)))
      JS
    end
    return if identifier.blank?

    wait_for(timeout:) do
      page.evaluate_script(<<~JS)
        (() => {
          const element = document.querySelector('[data-controller~="#{identifier}"]')
          return !!(element && window.Stimulus?.getControllerForElementAndIdentifier(element, "#{identifier}"))
        })()
      JS
    end
  end

  # init.coffee assigns window.pageScript once the page's class has bound its handlers, in
  # $(document).ready -- but click_link returns while the new document is still parsing, so
  # an interaction landing before then is swallowed with nothing on the page to say so
  def wait_for_page_script
    wait_for { page.evaluate_script("!!window.pageScript") }
  end

  # search--form#handlePopstate reconciles these to the address bar on a
  # back/forward; the results frame reloads separately and faster.
  RESTORED_FILTER_FIELDS = %w[search_email serial search_notes location distance].freeze

  # Navigate back, then wait for the filters to settle to the address bar so
  # callers don't read or fill against the restoration preview.
  def go_back_and_wait(wait: 10)
    page.go_back
    restored = Rack::Utils.parse_query(URI.parse(page.current_url).query)
    RESTORED_FILTER_FIELDS.each do |name|
      next unless page.has_selector?("input[name='#{name}']", wait: 0)
      expect(page).to have_field(name, with: restored[name].to_s, wait:)
    end
  end

  # capybara-playwright wraps click/find so a mid-action "Element is not attached
  # to the DOM" (Turbo re-rendering the field) becomes a StaleReferenceError that
  # Capybara auto-retries -- but its `set` path (fill_in) only rescues timeouts,
  # so the raw Playwright::Error escapes. Re-find and re-fill on detach, which is
  # what Capybara does for the wrapped actions.
  def fill_in(*args, **options, &block)
    retry_on_detach { super }
  end

  # Click an async hotwire_combobox option, re-finding it if a later async
  # response re-renders the listbox and detaches the node between find and click.
  # The options are a server round trip behind the typing, which a loaded runner can take
  # past Capybara's 2s default.
  # The pick filters once more, and Turbo renders that response by putting focus back where
  # it was when the render began - so a fill landing in that frame types into the field
  # filled before it. This waits for the response and the frame after it.
  def click_combobox_option(text)
    combobox = nil
    retry_on_detach do
      option = find(".hw-combobox__option", text:, match: :first, wait: 10)
      combobox = option.ancestor("[data-controller~='hw-combobox']")
      option.click
    end
    expect(combobox).to have_no_css("[data-pending]", wait: 10)
    page.evaluate_async_script("requestAnimationFrame(() => requestAnimationFrame(arguments[0]))")
  end

  # Takes the trigger (a page with two of them opens the same modal from either), which names
  # the dialog. The trigger's own command/commandfor is what opens it, so one click is enough
  # and a page that lost them fails here rather than opening once Stimulus catches up.
  def open_modal(trigger)
    element = trigger.is_a?(Capybara::Node::Element) ? trigger : find(trigger)
    retry_on_detach { element.click }
    expect(page).to have_css("##{element["commandfor"]}[open]")
  end

  # A dialog holding the page behind it pins the body - with overflow everywhere
  # except iOS, where only position sticks. Pass to have_css/have_no_css, so the
  # unlock gets Capybara's wait: closing a dialog fires `close` a task later.
  def scroll_locked_body
    "body[style*='overflow: hidden'], body[style*='position: fixed']"
  end

  # hotwire_combobox's scroll lock picks its mechanism at import from
  # navigator.platform, and only its iOS branch reaches document. Call before `visit`.
  def emulate_ios_platform
    page.driver.with_playwright_page do |playwright_page|
      playwright_page.add_init_script(script: "Object.defineProperty(navigator, 'platform', {get: () => 'iPhone'})")
    end
  end

  # iOS locks the page by preventing document's touchmove, which leaves no mark on
  # the body for scroll_locked_body to catch - and outlives the body it was taken for
  def touch_scroll_blocked?
    page.evaluate_script(<<~JS)
      (() => {
        const event = new TouchEvent('touchmove', {bubbles: true, cancelable: true, touches: [], targetTouches: [], changedTouches: []})
        document.body.dispatchEvent(event)
        return event.defaultPrevented
      })()
    JS
  end

  # The link out of the mail just delivered, minus the mailer's host - the app is on Capybara's
  def emailed_path(path)
    body = ActionMailer::Base.deliveries.last.html_part.body.decoded
    link = Nokogiri::HTML(body).css("a").map { |a| a["href"] }.compact.find { |href| href.include?(path) }
    expect(link).to be_present
    URI(link).request_uri
  end

  # The registration's emailed link, once its job has run
  def confirmation_link
    EmailJobs::PartialRegistrationJob.drain
    emailed_path("/register/confirm")
  end

  # Block until something no Capybara matcher can see is true - a route handler's record
  # of a request it answered, say
  def wait_for(timeout: 5)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    until yield
      raise "waited #{timeout}s for the block to be true" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      sleep 0.05
    end
  end

  # Holds requests matching `pattern` (and the block, when given) until the example calls
  # `release`, so a race runs in the order the example needs every time -- a timed delay only
  # wins it some of the time. Released stays released, so later requests don't hang.
  def hold_requests(pattern, &filter)
    RequestHold.new.tap do |hold|
      page.driver.with_playwright_page do |playwright_page|
        playwright_page.route(pattern, ->(route, request) {
          hold.wait if filter.nil? || filter.call(request)
          route.continue
        })
      end
    end
  end

  # The route handler runs on Playwright's thread, so the gate is a Queue
  class RequestHold
    def initialize
      @gate = Queue.new
      @held = false
    end

    def wait
      @held = true
      # Pushing the token back leaves the gate open for the next one
      @gate.push(@gate.pop)
    end

    def held? = @held

    # A pattern that stops matching holds nothing, leaving the example green against no race
    def release
      raise "hold_requests held nothing - has the pattern stopped matching?" unless @held
      @gate.push(:release)
    end
  end

  # Flash messages are fixed position, so an undismissed one intercepts clicks on
  # whatever it overlays. ui--alert wires the close button in `connect` and
  # application.js lazy loads controllers, so a click landing before that module
  # arrives is swallowed. Click again, the way a rider whose click did nothing
  # would, for the whole of `wait` - a click is the only thing that dismisses an
  # alert, so time spent waiting without clicking can never resolve one.
  def dismiss_flash_messages(wait: 10)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + wait
    loop do
      all("#flash-messages [aria-label='Close']", minimum: 1).each { |close| retry_on_detach { close.click } }
      break if page.has_no_css?("#flash-messages [role='alert']", wait: 1)
      break if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
    end
    expect(page).to have_no_css("#flash-messages [role='alert']", wait: 1)
  end

  # The donation modal greets a signed-in user on my_accounts#show, over the page and
  # intercepting every click until it's dismissed. Callers are on my_accounts#show with it
  # up, so a miss is a failure rather than a no-op -- except once dismissing it has set the
  # localStorage flag, after which the element still renders but can never open.
  def dismiss_donation_modal
    return if page.evaluate_script('localStorage.getItem("hideDonationModal")') == "true"
    expect(page).to have_css("#donationModal.in", wait: 5)

    click_button "No donation"
    # The backdrop outlives the modal's fade, and intercepts clicks while it does
    expect(page).to have_no_css(".modal-backdrop")
  end

  private

  # The settle is outside the driver block because evaluate_script returns nil while
  # the raw page is checked out -- the same trap the yields in hover_then_press avoid.
  def move_mouse(element, cap:)
    page.driver.with_playwright_page { |playwright_page| yield playwright_page.mouse }
    settle_animations(element, cap:)
  end

  # Retry a Playwright action when the node detaches mid-action -- the raw
  # Playwright::Error that Capybara's own retry doesn't rescue on this driver.
  def retry_on_detach(attempts: 3)
    tries = 0
    begin
      yield
    rescue Playwright::Error => e
      raise unless e.message.include?("not attached to the DOM") && (tries += 1) <= attempts
      sleep 0.1
      retry
    end
  end
end

RSpec.configure do |config|
  config.include IntegrationSpecHelpers, type: :system
end
