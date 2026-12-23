// Configure live-preview's markdown-it instance with GitHub-compatible extensions.
(function () {
  const createMarkdownIt = window.markdownit;
  const linkIcon =
    '<svg class="octicon octicon-link" viewBox="0 0 16 16" version="1.1" width="16" height="16" aria-hidden="true">'
    + '<path d="m7.775 3.275 1.25-1.25a3.5 3.5 0 1 1 4.95 4.95l-2.5 2.5a3.5 3.5 0 0 1-4.95 0 .751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018 1.998 1.998 0 0 0 2.83 0l2.5-2.5a2.002 2.002 0 0 0-2.83-2.83l-1.25 1.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042Zm-4.69 9.64a1.998 1.998 0 0 0 2.83 0l1.25-1.25a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042l-1.25 1.25a3.5 3.5 0 1 1-4.95-4.95l2.5-2.5a3.5 3.5 0 0 1 4.95 0 .751.751 0 0 1-.018 1.042.751.751 0 0 1-1.042.018 1.998 1.998 0 0 0-2.83 0l-2.5 2.5a1.998 1.998 0 0 0 0 2.83Z"></path>'
    + '</svg>';

  window.markdownit = function (...args) {
    const options = Object.assign({}, args[0], { linkify: true });
    const md = createMarkdownIt(options);

    if (window.markdownitFootnote) {
      md.use(window.markdownitFootnote);
    }
    if (window.markdownitTaskLists) {
      md.use(window.markdownitTaskLists);
    }
    if (window.markdownitGithubAlerts) {
      md.use(window.markdownitGithubAlerts);
    }
    if (window.markdownItAnchor && window.githubSlugger) {
      md.use(window.markdownItAnchor, {
        slugify: window.githubSlugger.slug,
        tabIndex: false,
        permalink: window.markdownItAnchor.permalink.ariaHidden({
          class: 'anchor',
          placement: 'before',
          space: false,
          symbol: linkIcon,
        }),
      });
    }

    md.renderer.rules.s_open = () => '<del>';
    md.renderer.rules.s_close = () => '</del>';

    const render = md.render.bind(md);
    md.render = function (source, env) {
      const html = render(source, env);
      if (!window.DOMPurify) {
        return html;
      }
      return window.DOMPurify.sanitize(html, {
        USE_PROFILES: { html: true, svg: true, mathMl: true },
        // GFM tagfilter removes these raw tags instead of executing/rendering them.
        FORBID_TAGS: [
          'title',
          'textarea',
          'style',
          'xmp',
          'iframe',
          'noembed',
          'noframes',
          'script',
          'plaintext',
        ],
      });
    };

    return md;
  };
})();
