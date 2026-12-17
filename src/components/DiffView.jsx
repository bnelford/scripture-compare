import { diffTexts } from '../utils.js'

export default function DiffView({ leftRef, rightRef, leftTitle, rightTitle, leftText, rightText }) {
  if (!leftText || !rightText) {
    return (
      <div className="flex-1 min-w-0">
        <div className="mb-2">
          <p className="text-center text-gray-400 dark:text-gray-600 py-12">Enter a reference to compare translations</p>
        </div>
      </div>
    )
  }

  const diffResult = diffTexts(leftText, rightText)

  const renderSide = (isLeft) => {
    return diffResult.map((part, i) => {
      if (isLeft && part.added) return null
      if (!isLeft && part.removed) return null
      if (part.removed && isLeft) {
        return <span key={i} className="bg-red-200 text-red-900 px-0.5 rounded dark:bg-red-900/60 dark:text-red-200 line-through">{part.value}</span>
      }
      if (part.added && !isLeft) {
        return <span key={i} className="bg-green-200 text-green-900 px-0.5 rounded dark:bg-green-900/60 dark:text-green-200">{part.value}</span>
      }
      return <span key={i}>{part.value}</span>
    })
  }

  return (
    <div className="flex-1 min-w-0 grid grid-cols-2 gap-4">
      <div>
        {leftTitle && <h3 className="text-sm font-bold text-gray-700 dark:text-gray-300 mb-1">{leftTitle}</h3>}
        <h4 className="text-xs font-semibold text-gray-400 dark:text-gray-500 mb-2">{leftRef}</h4>
        <div className="bg-white dark:bg-gray-900 rounded-lg border border-gray-200 dark:border-gray-700 p-4 leading-relaxed text-base min-h-[100px] whitespace-pre-wrap break-words">
          {renderSide(true)}
        </div>
      </div>
      <div>
        {rightTitle && <h3 className="text-sm font-bold text-gray-700 dark:text-gray-300 mb-1">{rightTitle}</h3>}
        <h4 className="text-xs font-semibold text-gray-400 dark:text-gray-500 mb-2">{rightRef}</h4>
        <div className="bg-white dark:bg-gray-900 rounded-lg border border-gray-200 dark:border-gray-700 p-4 leading-relaxed text-base min-h-[100px] whitespace-pre-wrap break-words">
          {renderSide(false)}
        </div>
      </div>
    </div>
  )
}