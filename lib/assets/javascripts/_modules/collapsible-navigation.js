(function ($, Modules) {
  'use strict'

  Modules.CollapsibleNavigation = function () {
    let $contentPane
    let $nav
    let $topLevelItems

    this.start = function ($element) {
      $contentPane = $('.app-pane__content')
      $nav = $element
      $topLevelItems = $nav.find('> ul > li')

      // Attach collapsible heading functionality,on mobile and desktop
      collapsibleHeadings()
      openActiveHeading()
      // Page scroll is on the window (sticky TOC layout); keep listening in case
      // a consumer still scrolls .app-pane__content independently.
      $(window).on('scroll', _.debounce(openActiveHeading, 100, { maxWait: 100 }))
      $contentPane.on('scroll', _.debounce(openActiveHeading, 100, { maxWait: 100 }))
    }

    function collapsibleHeadings () {
      for (let i = $topLevelItems.length - 1; i >= 0; i--) {
        const $topLevelItem = $($topLevelItems[i])
        const $heading = $topLevelItem.find('> a')
        const $listing = $topLevelItem.find('> ul')
        const id = 'toc-' + $heading.text().toLowerCase().replace(/\s+/g, '-')
        // Only add collapsible functionality if there are children.
        if ($listing.length === 0) {
          continue
        }
        $topLevelItem.addClass('collapsible')
        const arrayOfIds = []
        $listing.each(function (i) {
          const uniqueId = id + '-' + i
          arrayOfIds.push(uniqueId)
          $(this).addClass('collapsible__body')
            .attr('id', uniqueId)
        })
        $heading.addClass('collapsible__heading')
          .after('<button class="collapsible__toggle" aria-expanded="false" aria-controls="' + arrayOfIds.join(' ') + '"><span class="collapsible__toggle-label">Expand ' + $heading.text() + '</span><span class="collapsible__toggle-icon" aria-hidden="true"></button>')
        $topLevelItem.on('click', '.collapsible__toggle', function (e) {
          e.preventDefault()
          const $parent = $(this).parent()
          toggleHeading($parent)
        })
      }
    }

    function toggleHeading ($topLevelItem) {
      const setOpen = !$topLevelItem.hasClass('is-open')

      const $heading = $topLevelItem.find('> a')
      const $button = $topLevelItem.find('.collapsible__toggle')
      const $toggleLabel = $topLevelItem.find('.collapsible__toggle-label')

      $topLevelItem.toggleClass('is-open', setOpen)
      $button.attr('aria-expanded', setOpen ? 'true' : 'false')
      $toggleLabel.text(setOpen ? 'Collapse ' + $heading.text() : 'Expand ' + $heading.text())
    }

    /**
     * Returns an absolute pathname to $target by combining it with window.location.href
     * @param $target The target whose pathname to return. This may be an anchor with an absolute or relative href.
     * @returns {string} The absolute pathname of $target
     */
    function getAbsolutePath ($target) {
      return new URL($target.attr('href'), window.location.href).pathname
    }

    function openActiveHeading () {
      let $activeElement
      const currentPath = window.location.pathname
      for (let i = $topLevelItems.length - 1; i >= 0; i--) {
        const $element = $($topLevelItems[i])
        const $heading = $element.find('> a')
        // Check if this item href matches
        if (getAbsolutePath($heading) === currentPath) {
          $activeElement = $element
          break
        }
        // Otherwise check the children
        const $children = $element.find('li > a')
        const $matchingChildren = $children.filter(function (_) {
          return getAbsolutePath($(this)) === currentPath
        })
        if ($matchingChildren.length) {
          $activeElement = $element
          break
        }
      }
      if ($activeElement && !$activeElement.hasClass('is-open')) {
        toggleHeading($activeElement)
      }
    }
  }
})(jQuery, window.GOVUK.Modules)
