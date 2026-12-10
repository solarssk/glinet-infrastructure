export function readDocsImpactDeclaration(body) {
  return {
    docsUpdated: /^- \[[xX]\] Docs updated\s*$/m.test(body),
    noDocsUpdate: /^- \[[xX]\] No doc update needed: (?!<state the reason>\s*$)\S.+$/m.test(body),
  };
}
