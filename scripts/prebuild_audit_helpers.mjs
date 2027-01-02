export function hasConflictMarkers(source) {
  return /^(<<<<<<<|=======|>>>>>>>)(?:\\s.*)?$/m.test(source);
}

export function hasIncompletePlaceholder(source) {
  const markers = [['TODO', 'IMPLEMENT'].join('_'), ['Unimplemented', 'Error'].join('')];
  const escaped = String.fromCharCode(92);
  const pattern = new RegExp(markers[0] + '|' + markers[1] + escaped + 's*' + escaped + '(');
  return pattern.test(source);
}
