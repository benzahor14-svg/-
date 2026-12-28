// הופך את הרשימה של הלקוח לפריטים: { key, value, text }
export function parseList(text) {
  return text.replace(/\p{Cc}/gu, (c) => (c === '\n' ? c : ' ')).split('\n')
    .flatMap((line) => (line.includes(':') ? [line] : line.split(/[,،]/)))
    .map((line) => line.replace(/^\s*(?:[-*•]|\d+[.)])\s*/, '').trim())
    .filter(Boolean)
    .slice(0, 60)
    .map((item) => {
      const match = item.match(/^([^:]{1,40}):\s*(?!\/\/)(.+)$/);
      return match ? { key: match[1].trim(), value: match[2].trim(), text: item } : { text: item };
    });
}

/** מוציא מהרשימה פריט שהכותרת שלו מתאימה. */
export function take(items, pattern) {
  const index = items.findIndex((item) => item.key && pattern.test(item.key));
  return index < 0 ? undefined : items.splice(index, 1)[0].value;
}

export const fileName = (name, extension) =>
  `${name.replace(/[^\p{L}\p{N}]+/gu, '-').replace(/^-|-$/g, '').slice(0, 40) || 'project'}.${extension}`;
